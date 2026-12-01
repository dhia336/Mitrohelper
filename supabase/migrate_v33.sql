-- v0.63: TRUST LEVELS. Run once in the Supabase SQL editor; safe to re-run. Needs v16..v32 (report, report_incident, unverified_ok, admin_act).
-- Three levels per device, computed the same way as the admin Suspects score (from sightings/votes), plus admin overrides:
--   normal  : every limit as before.
--   trusted : (a) up to 3 reports in a row (3 per 2 min, 6 per 10 min) at ANY station/line/direction, not only interchanges;
--             stop alerts: up to 3 per 10 min at any station; (b) never asked for the CAPTCHA (no unverified quota used).
--             Everything else (same-train merge, IP caps, bans, auto-pause, one vote per sighting) is unchanged.
--   admin   : the owner's own rider device ("Link this browser" in /admin > Trust). No rate limit, no 'slow', no 'blocked', no ban check
--             on report/report_incident, no CAPTCHA, and it is never auto-paused (is_blocked() = false), so votes/waiting work too.
-- AUTOMATIC trust (last 30 days, see trust_core): points = veteran 4 (first report >= 14 days ago) + regular 6 (reports on >= 10 days) or active 4 (>= 5 days)
--   + confirmed+ 6 (>= 15 reports with a 👍 from another rider) or confirmed 4 (>= 5) + accurate 3 (>= 10 reports, none hidden, 👎 <= 👍).
--   Trusted when score >= 12 AND clean (no sighting hidden by riders in 30 days, not mostly downvoted, not banned, not auto-paused).
-- ADMIN OVERRIDE (table trust_override): 'trusted' = granted by hand (kept even if the score is low), 'none' = trust REVOKED (stays normal even if the score qualifies),
--   'admin' = unlimited device. No row = automatic. A banned or auto-paused device is refused first, trusted or not.
create table if not exists trust_override(k text primary key, level text not null check (level in ('trusted','admin','none')), note text, at timestamptz not null default now());
alter table trust_override enable row level security;   -- no policies: Worker only

-- one source of truth for the score: all devices (p_dev null) or one device
create or replace function trust_core(p_dev text default null)
returns table(dev text, total int, days int, first_at timestamptz, last_at timestamptz, confirmed int, ups int, downs int, hidden int, score int, reasons text[], clean boolean)
language sql stable security definer set search_path=public as $$
  with b as (
    select s.dev, count(*)::int total,
           count(distinct (s.seen_at at time zone 'Africa/Tunis')::date)::int days,
           min(s.seen_at) first_at, max(s.seen_at) last_at,
           (count(*) filter (where s.up>=1 and s.down-s.up<2))::int confirmed,
           coalesce(sum(s.up),0)::int ups, coalesce(sum(s.down),0)::int downs,
           (count(*) filter (where s.down-s.up>=2))::int hidden
    from sightings s
    where s.seen_at>now()-interval '30 days' and s.dev is not null and (p_dev is null or s.dev=p_dev)
    group by s.dev),
  j as (
    select b.*,
      array_remove(array[
        case when b.first_at<=now()-interval '14 days' then 'veteran' end,
        case when b.days>=10 then 'regular' when b.days>=5 then 'active' end,
        case when b.confirmed>=15 then 'confirmed+' when b.confirmed>=5 then 'confirmed' end,
        case when b.total>=10 and b.hidden=0 and b.downs<=b.ups then 'accurate' end],null) reasons,
      (case when b.first_at<=now()-interval '14 days' then 4 else 0 end
       + case when b.days>=10 then 6 when b.days>=5 then 4 else 0 end
       + case when b.confirmed>=15 then 6 when b.confirmed>=5 then 4 else 0 end
       + case when b.total>=10 and b.hidden=0 and b.downs<=b.ups then 3 else 0 end) score
    from b)
  select j.dev, j.total, j.days, j.first_at, j.last_at, j.confirmed, j.ups, j.downs, j.hidden, j.score, j.reasons,
         (j.hidden=0 and not (j.downs>=3 and j.downs>j.ups*2)
          and not exists(select 1 from banned x where x.k=j.dev) and not is_blocked(j.dev)) clean
  from j $$;

-- effective level of one device: admin | trusted | normal (threshold 12 lives here and in admin_trust_list)
create or replace function trust_info(p_dev text) returns json language sql stable security definer set search_path=public as $$
  with x as (
    select (select o.level from trust_override o where o.k=p_dev) ov,
           (select c.score from trust_core(p_dev) c) sc,
           (select c.reasons from trust_core(p_dev) c) rs,
           coalesce((select c.score>=12 and c.clean from trust_core(p_dev) c),false) auto)
  select json_build_object(
    'level', case when ov='admin' then 'admin' when ov='none' then 'normal' when ov='trusted' then 'trusted' when auto then 'trusted' else 'normal' end,
    'auto', auto, 'override', ov, 'score', coalesce(sc,0), 'reasons', coalesce(rs,'{}'::text[]), 'need', 12)
  from x $$;
create or replace function trust_level(p_dev text) returns text language sql stable security definer set search_path=public as $$
  select trust_info(p_dev)->>'level' $$;

-- an admin device is never auto-paused (covers report, vote, report_incident, vote_incident, wait_set which all call is_blocked)
create or replace function is_blocked(p_dev text) returns boolean language sql stable set search_path=public as $$
  select not exists(select 1 from trust_override where k=p_dev and level='admin')
     and ((select count(*) from sightings where dev=p_dev and seen_at>now()-interval '24 hours' and down-up>=2)>=3
       or (select count(*) from sightings where dev=p_dev and seen_at>now()-interval '7 days' and down-up>=2)>=6) $$;

-- CAPTCHA: trusted and admin devices skip it (and use none of the unverified quota)
create or replace function unverified_ok(p_dev text, p_ip text) returns boolean
language plpgsql security definer set search_path=public as $$
declare v_ip text := md5(coalesce(p_ip,'?'));
begin
  if p_dev is null or length(p_dev)<16 then return false; end if;
  if trust_level(p_dev) in ('admin','trusted') then return true; end if;
  delete from unverified_log where at < now()-interval '2 days';
  if (select count(*) from unverified_log where at>now()-interval '10 minutes')>=40 then return false; end if;   -- surge: captcha for everyone
  if (select count(*) from unverified_log where dev=p_dev and at>now()-interval '1 day')>=6 then return false; end if;
  if (select count(*) from unverified_log where ip=v_ip and at>now()-interval '1 hour')>=20 then return false; end if;
  insert into unverified_log(dev,ip) values(p_dev,v_ip);
  return true;
end $$;

-- report(): v25 + admin bypass + trusted 3-in-a-row
create or replace function report(p_station int, p_dir text, p_dev text, p_ip text) returns text
language plpgsql security definer set search_path=public as $$
declare v_ip text := md5(coalesce(p_ip,'?')); v_new bigint; v_old record; v_up int; v_mins int := 3; v_key text; v_line text; d text; v_adm boolean; v_slow boolean;
begin
  if p_dev is null or length(p_dev)<16 or p_dir not in ('a','b','x') then return 'bad'; end if;
  v_adm := exists(select 1 from trust_override where k=p_dev and level='admin');
  if not v_adm then
    if exists(select 1 from banned where k in (p_dev,v_ip)) then return 'bad'; end if;
    if is_blocked(p_dev) then return 'blocked'; end if;
  end if;
  select station_key(id), line_id into v_key, v_line from stations where id=p_station;
  if v_key is null then return 'bad'; end if;
  if not v_adm and exists(select 1 from sightings where dev=p_dev and seen_at>now()-interval '2 minutes') then
    -- interchange exception (v16/v17); anything else inside 2 minutes is too fast ...
    v_slow := exists(select 1 from sightings x join stations sx on sx.id=x.station_id
              where x.dev=p_dev and x.seen_at>now()-interval '2 minutes' and (station_key(sx.id) is distinct from v_key or (sx.line_id=v_line and (sx.id<>p_station or p_dir='x' or x.dir=p_dir))))
       or (select count(*) from sightings where dev=p_dev and seen_at>now()-interval '2 minutes')>=3-(p_dir='x')::int
       or (select count(*) from sightings where dev=p_dev and seen_at>now()-interval '10 minutes')>=5-(p_dir='x')::int;
    -- ... except for a TRUSTED device: up to 3 in a row anywhere (3 per 2 min, 6 per 10 min; 'x' counts as 2)
    if v_slow and trust_level(p_dev)='trusted' then
      v_slow := not ((select count(*) from sightings where dev=p_dev and seen_at>now()-interval '2 minutes') < 3-(p_dir='x')::int
                 and (select count(*) from sightings where dev=p_dev and seen_at>now()-interval '10 minutes') < 6-(p_dir='x')::int);
    end if;
    if v_slow then return 'slow'; end if;
  end if;
  if not v_adm and (select count(*) from sightings where ip=v_ip and seen_at>now()-interval '1 hour')>120 then return 'slow'; end if; -- generous: mobile carriers share IPs
  foreach d in array (case when p_dir='x' then array['a','b'] else array[p_dir] end) loop
    v_up := 0;
    insert into sightings(station_id,dir,dev,ip) values(p_station,d,p_dev,v_ip) returning id into v_new;
    select * into v_old from sightings
    where station_id=p_station and dir=d and id<>v_new
      and seen_at>now()-make_interval(mins => v_mins+2*least(up,4)) and down-up<2
    order by seen_at desc limit 1;
    if found then
      update votes set sighting_id=v_new where sighting_id=v_old.id;                                    -- keep who already voted
      if v_old.dev<>p_dev then
        insert into votes(sighting_id,dev,v,ip) values(v_new,v_old.dev,1,v_old.ip) on conflict do nothing; -- the old reporter cannot also tap 👍
        if found then v_up := 1; end if;
      end if;
      update sightings set up=v_old.up+v_up, down=v_old.down where id=v_new;
      delete from sightings where id=v_old.id;
    end if;
  end loop;
  return 'ok';
end $$;

-- report_incident(): v21 + admin bypass + trusted 3 per 10 min at any station
create or replace function report_incident(p_station int, p_dev text, p_ip text, p_dir text default null) returns text
language plpgsql security definer set search_path=public as $$
declare v_ip text := md5(coalesce(p_ip,'?')); v_id bigint; v_key text; v_line text; v_dir text := case when p_dir in ('a','b','x') then p_dir else null end; v_adm boolean; v_slow boolean;
begin
  if p_dev is null or length(p_dev)<16 then return 'bad'; end if;
  v_adm := exists(select 1 from trust_override where k=p_dev and level='admin');
  if not v_adm then
    if exists(select 1 from banned where k in (p_dev,v_ip)) then return 'bad'; end if;
    if is_blocked(p_dev) then return 'blocked'; end if;
  end if;
  select station_key(id), line_id into v_key, v_line from stations where id=p_station;
  if v_key is null then return 'bad'; end if;
  if not v_adm and exists(select 1 from incidents where dev=p_dev and seen_at>now()-interval '10 minutes') then
    v_slow := exists(select 1 from incidents x join stations sx on sx.id=x.station_id
              where x.dev=p_dev and x.seen_at>now()-interval '10 minutes' and (station_key(sx.id) is distinct from v_key or sx.line_id=v_line))
       or (select count(*) from incidents where dev=p_dev and seen_at>now()-interval '10 minutes')>=3;
    if v_slow and trust_level(p_dev)='trusted' then   -- trusted: any station, still at most 3 per 10 min
      v_slow := (select count(*) from incidents where dev=p_dev and seen_at>now()-interval '10 minutes')>=3;
    end if;
    if v_slow then return 'slow'; end if;
  end if;
  if not v_adm and (select count(*) from incidents where ip=v_ip and seen_at>now()-interval '1 hour')>30 then return 'slow'; end if;
  select id into v_id from live_incidents
   where station_id=p_station and (dir is null or v_dir is null or dir='x' or v_dir='x' or dir=v_dir)
   order by seen_at desc limit 1;
  if v_id is not null then  -- already live here (same direction): this device confirms it (once per device) and keeps it alive
    insert into incident_votes(incident_id,dev,v,ip) values(v_id,p_dev,1,v_ip) on conflict do nothing;
    if found then update incidents set up=up+1, last_at=now() where id=v_id; end if;
    return 'ok';
  end if;
  insert into incidents(station_id,dev,ip,up,last_at,dir) values(p_station,p_dev,v_ip,1,now(),v_dir) returning id into v_id;
  insert into incident_votes(incident_id,dev,v,ip) values(v_id,p_dev,1,v_ip);
  return 'ok';
end $$;

-- admin: list of trusted / granted / revoked / admin devices and riders close to trusted (score >= 6)
create or replace function admin_trust_list() returns json language sql stable security definer set search_path=public as $$
  with c as (select * from trust_core(null)),
  keys as (select dev k from c union select k from trust_override),
  r as (
    select k.k dev, o.level ov, c.score, c.reasons, c.total, c.days, c.confirmed, c.ups, c.downs, c.hidden, c.first_at, c.last_at, c.clean,
           coalesce(c.score>=12 and c.clean,false) auto, o.note, o.at ov_at
    from keys k left join c on c.dev=k.k left join trust_override o on o.k=k.k),
  f as (select r.*, case when ov='admin' then 'admin' when ov='none' then 'normal' when ov='trusted' then 'trusted' when auto then 'trusted' else 'normal' end level from r),
  g as (
    select f.dev, f.level, f.ov override, f.auto, coalesce(f.score,0) score, coalesce(f.reasons,'{}'::text[]) reasons, coalesce(f.total,0) total, coalesce(f.days,0) days,
           coalesce(f.confirmed,0) confirmed, coalesce(f.ups,0) ups, coalesce(f.downs,0) downs, coalesce(f.hidden,0) hidden, f.first_at, f.last_at, coalesce(f.clean,true) clean,
           f.note, f.ov_at, exists(select 1 from banned b where b.k=f.dev) banned, is_blocked(f.dev) paused,
           case when f.level='admin' then 0 when f.level='trusted' then 1 when f.ov='none' then 2 else 3 end rank
    from f where f.level<>'normal' or f.ov is not null or coalesce(f.score,0)>=6
    order by rank, coalesce(f.score,0) desc, f.last_at desc nulls last limit 150)
  select json_build_object('need',12,'devices',(select coalesce(json_agg(g order by g.rank, g.score desc, g.last_at desc nulls last),'[]'::json) from g)) $$;

-- admin_act: v15 + trust_grant / trust_revoke / trust_clear / admin_link / admin_unlink
create or replace function admin_act(p_act text, p_id bigint, p_k text, p_note text, p_ip text) returns text language plpgsql security definer set search_path=public as $$
declare n int := 0;
begin
  if p_act='del_sighting' then
    delete from sightings where id=p_id; get diagnostics n = row_count;
    if n=0 then return 'nf'; end if;
    insert into admin_log(act,target,note,ip) values(p_act,p_id::text,left(p_note,200),p_ip);
  elsif p_act='del_incident' then
    delete from incidents where id=p_id; get diagnostics n = row_count;
    if n=0 then return 'nf'; end if;
    insert into admin_log(act,target,note,ip) values(p_act,p_id::text,left(p_note,200),p_ip);
  elsif p_act in ('ban','unban','purge_dev','ok','unok','undo_votes','trust_grant','trust_revoke','trust_clear','admin_link','admin_unlink') then
    if p_k is null or p_k !~ '^[A-Za-z0-9_-]{16,64}$' then return 'bad'; end if;
    if p_act in ('trust_grant','trust_revoke','trust_clear') and exists(select 1 from trust_override where k=p_k and level='admin') then return 'bad'; end if; -- unlink the admin device first
    if p_act='ban' then insert into banned(k) values(p_k) on conflict do nothing;
    elsif p_act='unban' then delete from banned where k=p_k; get diagnostics n = row_count; if n=0 then return 'nf'; end if;
    elsif p_act='ok' then insert into admin_reviewed(k,note) values(p_k,left(p_note,200)) on conflict(k) do update set at=now(), note=excluded.note;
    elsif p_act='unok' then delete from admin_reviewed where k=p_k; get diagnostics n = row_count; if n=0 then return 'nf'; end if;
    elsif p_act='undo_votes' then
      with d as (delete from votes where dev=p_k and v=-1 and at>now()-interval '7 days' returning sighting_id),
           c as (select sighting_id, count(*) k from d group by sighting_id)
      update sightings s set down=greatest(s.down-c.k,0) from c where s.id=c.sighting_id;
    elsif p_act='trust_grant' then
      insert into trust_override(k,level,note) values(p_k,'trusted',left(p_note,200)) on conflict(k) do update set level='trusted', note=excluded.note, at=now();
    elsif p_act='trust_revoke' then
      insert into trust_override(k,level,note) values(p_k,'none',left(p_note,200)) on conflict(k) do update set level='none', note=excluded.note, at=now();
    elsif p_act='trust_clear' then
      delete from trust_override where k=p_k and level in ('trusted','none'); get diagnostics n = row_count; if n=0 then return 'nf'; end if;
    elsif p_act='admin_link' then
      insert into trust_override(k,level,note) values(p_k,'admin',left(p_note,200)) on conflict(k) do update set level='admin', note=excluded.note, at=now();
    elsif p_act='admin_unlink' then
      delete from trust_override where k=p_k and level='admin'; get diagnostics n = row_count; if n=0 then return 'nf'; end if;
    else
      delete from sightings where dev=p_k and seen_at>now()-interval '7 days';
      delete from incidents where dev=p_k and seen_at>now()-interval '7 days';
    end if;
    insert into admin_log(act,target,note,ip) values(p_act,p_k,left(p_note,200),p_ip);
  else return 'bad'; end if;
  return 'ok';
end $$;

revoke all on function trust_core(text), trust_info(text), trust_level(text), admin_trust_list(), admin_act(text,bigint,text,text,text) from public, anon, authenticated;
grant execute on function trust_core(text), trust_info(text), trust_level(text), admin_trust_list(), admin_act(text,bigint,text,text,text) to service_role;
revoke all on function is_blocked(text), unverified_ok(text,text), report(int,text,text,text), report_incident(int,text,text,text) from public, anon, authenticated;
grant execute on function is_blocked(text), unverified_ok(text,text), report(int,text,text,text), report_incident(int,text,text,text) to service_role;
