-- v0.58: (1) "I'm waiting at X" counts, (2) admin: average visitors/reporters per day with % change vs the previous week.
-- Safe to re-run. Needs is_blocked() and banned (schema.sql). Run BEFORE deploying the Worker/web v0.58 (an old SQL + new Worker just shows no counts).
-- 1) One row per device = the station it waits at. Counted for 15 min after `at`; the app re-sends after 10 min ("still waiting"), which resets `at`.
create table if not exists waiting(dev text primary key, station_id int not null references stations on delete cascade,
  ip text, since timestamptz not null default now(), at timestamptz not null default now());
create index if not exists waiting_at on waiting(at);
alter table waiting enable row level security; -- no policies: anon cannot read or write

create or replace function wait_set(p_dev text, p_ip text, p_station int) returns text
language plpgsql security definer set search_path=public as $$
declare v_ip text := md5(coalesce(p_ip,'?')); r waiting%rowtype;
begin
  if p_dev is null or length(p_dev)<16 then return 'bad'; end if;
  if exists(select 1 from banned where k in (p_dev,v_ip)) then return 'bad'; end if;
  if is_blocked(p_dev) then return 'blocked'; end if;
  if not exists(select 1 from stations where id=p_station) then return 'bad'; end if;
  select * into r from waiting where dev=p_dev;
  if found and r.station_id=p_station and r.at>now()-interval '1 minute' then return 'ok'; end if;   -- double tap: nothing to do
  if (select count(*) from waiting where ip=v_ip and dev<>p_dev and at>now()-interval '15 minutes')>=25 then return 'slow'; end if; -- one shared IP can't fake a crowd
  insert into waiting(dev,station_id,ip) values(p_dev,p_station,v_ip)
  on conflict (dev) do update set station_id=excluded.station_id, ip=excluded.ip, at=now(),
    since=case when waiting.station_id=excluded.station_id and waiting.at>now()-interval '15 minutes' then waiting.since else now() end;
  if random()<0.05 then delete from waiting where at<now()-interval '1 day'; end if;
  return 'ok';
end $$;

create or replace function wait_clear(p_dev text, p_ip text) returns text
language plpgsql security definer set search_path=public as $$
begin
  if p_dev is null or length(p_dev)<16 then return 'bad'; end if;
  delete from waiting where dev=p_dev; return 'ok';
end $$;

-- {"<station_id>": n, ...}: distinct devices waiting in the last 15 min (banned / auto-paused devices not counted). No device ids leave the database.
create or replace function waiting_counts() returns json language sql stable security definer set search_path=public as $$
  select coalesce(json_object_agg(station_id,n),'{}'::json) from (
    select w.station_id, count(*) n from waiting w
    where w.at>now()-interval '15 minutes' and not exists(select 1 from banned b where b.k in (w.dev,w.ip)) and not is_blocked(w.dev)
    group by 1) x
$$;

revoke all on function wait_set(text,text,int), wait_clear(text,text), waiting_counts() from public, anon, authenticated;
grant execute on function wait_set(text,text,int), wait_clear(text,text), waiting_counts() to service_role;

-- 2) Admin: average per day over the last 7 COMPLETE days (yesterday back) vs the 7 days before. visits = devices that opened the app (v11); reporters = distinct devices with a sighting that day (Tunis date).
create or replace function admin_avg_users() returns json language sql stable security definer set search_path=public as $$
with t as (select (now() at time zone 'Africa/Tunis')::date td),
v as (select day d, count(*) n from visits where day>=current_date-14 and day<current_date group by 1),
r as (select (seen_at at time zone 'Africa/Tunis')::date d, count(distinct dev) n from sightings, t
      where (seen_at at time zone 'Africa/Tunis')::date between t.td-14 and t.td-1 group by 1),
x as (select
  (select coalesce(sum(n),0) from v where d>=current_date-7) vc,
  (select coalesce(sum(n),0) from v where d<current_date-7) vp,
  (select coalesce(sum(n),0) from r, t where d>=t.td-7) rc,
  (select coalesce(sum(n),0) from r, t where d<t.td-7) rp)
select json_build_object(
  'vis_avg',round(vc/7.0,1),'vis_prev',round(vp/7.0,1),'vis_pct',case when vp=0 then null else round((vc-vp)*100.0/vp,1) end,
  'rep_avg',round(rc/7.0,1),'rep_prev',round(rp/7.0,1),'rep_pct',case when rp=0 then null else round((rc-rp)*100.0/rp,1) end) from x
$$;
revoke all on function admin_avg_users() from public, anon, authenticated;
grant execute on function admin_avg_users() to service_role;
