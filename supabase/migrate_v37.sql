-- v0.67 (migrate_v37): optional TAGS on a sighting: crowded / empty / old train / new train.
-- Run in the Supabase SQL editor (TEST project first); safe to re-run. NEEDS: migrate_v33 (report() with trust levels), v32 (live view), v15 (admin_recent).
-- Run it BEFORE deploying the Worker v0.67 (an old Worker keeps working against this SQL: p_tags has a default, so a 4-argument call still works).
--
-- STORAGE: sightings.tags smallint, a bitmask:  1 = crowded   2 = empty   4 = old train   8 = new train.   0 = no tag (every existing row).
--   crowded and empty exclude each other, old and new exclude each other; one of each pair may be combined.
--   Allowed values: 0 1 2 4 5 6 8 9 10 (a CHECK constraint enforces it, so no code path can store anything else).
-- report(p_station, p_dir, p_dev, p_ip, p_tags default 0): everything from v33 is unchanged (bad/blocked/slow rules, trusted + admin exceptions, IP cap,
--   direction 'x' = one sighting per direction, same-train merge with votes moving over). New: p_tags is validated FIRST; an invalid value returns 'bad'
--   and nothing is stored or counted. When two reports of the same train merge, each PAIR keeps the most recent non-empty choice: the new report's
--   crowded/empty if it chose one, else the older sighting's; same for old/new. A merge never erases a tag.
-- live view: new LAST column `tags` (logic identical to v32). live_all() (used by /api/live) returns it automatically (json_agg of the view row).
-- admin_recent(): rows carry `tags` (moderation list).

alter table sightings add column if not exists tags smallint not null default 0;
do $$ begin
  if not exists (select 1 from pg_constraint where conname='sightings_tags_ok' and conrelid='sightings'::regclass) then
    alter table sightings add constraint sightings_tags_ok check (tags between 0 and 15 and (tags & 3) <> 3 and (tags & 12) <> 12);
  end if;
end $$;

-- live view = v32 + tags (appended at the END, as CREATE OR REPLACE VIEW requires)
create or replace view live as
with cand as (
  select s.id, st.line_id, s.station_id, s.dir, s.seen_at, s.up, s.down, s.tags
  from sightings s join stations st on st.id=s.station_id
  where s.seen_at > now()-interval '30 days' and s.down-s.up<2
    and not exists(select 1 from sightings n where n.station_id=s.station_id and n.dir=s.dir
                   and n.seen_at>s.seen_at and n.seen_at<=s.seen_at+make_interval(mins => 4+2*least(s.up,4)) and n.down-n.up<2)
), r as (
  select c.*,
    row_number() over (partition by line_id, dir order by seen_at desc, id desc) as rn,
    row_number() over (partition by station_id, dir order by seen_at desc, id desc) as rs
  from cand c
), f as (
  select r.*, row_number() over (partition by line_id, dir order by seen_at desc, id desc) as rr from r where rs=1
)
select id, line_id, station_id, dir, seen_at, up, down, tags from r where seen_at > now()-interval '90 minutes' and rn<=5
union
select id, line_id, station_id, dir, seen_at, up, down, tags from f where rr<=3;
grant select on live to anon;

-- report(): v33 + p_tags. The 4-argument version is dropped first: two overloads would make a 4-argument RPC call ambiguous.
drop function if exists report(int,text,text,text);
create or replace function report(p_station int, p_dir text, p_dev text, p_ip text, p_tags int default 0) returns text
language plpgsql security definer set search_path=public as $$
declare v_ip text := md5(coalesce(p_ip,'?')); v_new bigint; v_old record; v_up int; v_mins int := 3; v_key text; v_line text; d text; v_adm boolean; v_slow boolean; v_t int;
begin
  if p_dev is null or length(p_dev)<16 or p_dir not in ('a','b','x') then return 'bad'; end if;
  if p_tags is null or p_tags not in (0,1,2,4,5,6,8,9,10) then return 'bad'; end if;                 -- strict: nothing stored, nothing counted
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
    insert into sightings(station_id,dir,dev,ip,tags) values(p_station,d,p_dev,v_ip,p_tags::smallint) returning id into v_new;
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
      -- tags: per pair (crowded/empty = bits 1+2, old/new = bits 4+8) the newest non-empty choice wins; the new report is the newest
      v_t := (case when (p_tags & 3)  <> 0 then p_tags & 3  else v_old.tags & 3  end)
           | (case when (p_tags & 12) <> 0 then p_tags & 12 else v_old.tags & 12 end);
      update sightings set up=v_old.up+v_up, down=v_old.down, tags=v_t::smallint where id=v_new;
      delete from sightings where id=v_old.id;
    end if;
  end loop;
  return 'ok';
end $$;
revoke all on function report(int,text,text,text,int) from public, anon, authenticated;
grant execute on function report(int,text,text,text,int) to service_role;

-- admin_recent(): v15 + tags in every row (same arguments, same result shape plus one field)
create or replace function admin_recent(p_limit int default 80, p_line text default null, p_dir text default null, p_status text default null,
    p_dev text default null, p_hours int default null, p_before bigint default null, p_station text default null)
returns json language sql stable security definer set search_path=public as $$
  with f as (
    select s.id, s.seen_at, st.line_id line, coalesce(st.fr,st.en,st.ar) station, s.dir, s.dev, s.ip, s.up, s.down, s.tags,
           (s.down-s.up>=2) hidden, exists(select 1 from banned b where b.k in (s.dev,s.ip)) banned, is_blocked(s.dev) paused
    from sightings s join stations st on st.id=s.station_id
    where (p_line is null or st.line_id=p_line)
      and (p_dir is null or s.dir=p_dir)
      and (p_hours is null or s.seen_at>now()-make_interval(hours=>least(greatest(p_hours,1),24*90)))
      and (p_dev is null or left(s.dev,length(p_dev))=p_dev or left(s.ip,length(p_dev))=p_dev)
      and (p_station is null or position(lower(p_station) in lower(coalesce(st.fr,'')||' '||coalesce(st.en,'')||' '||coalesce(st.ar,'')))>0)
  ), g as (
    select * from f where
      case coalesce(p_status,'')
        when 'hidden' then hidden when 'rejected' then down>0 when 'confirmed' then up>0
        when 'paused' then paused when 'banned' then banned when 'flagged' then (hidden or paused or banned)
        else true end
  ), pg as (select * from g where p_before is null or id<p_before order by id desc limit least(greatest(coalesce(p_limit,80),1),200))
  select json_build_object(
    'rows', (select coalesce(json_agg(pg order by pg.id desc),'[]'::json) from pg),
    'total', (select count(*) from g),
    'more', (select count(*) from g where p_before is null or id<p_before) > (select count(*) from pg)) $$;
revoke all on function admin_recent(int,text,text,text,text,int,bigint,text) from public, anon, authenticated;
grant execute on function admin_recent(int,text,text,text,text,int,bigint,text) to service_role;

notify pgrst, 'reload schema';
