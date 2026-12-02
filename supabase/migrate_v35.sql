-- v0.65 (migrate_v35): "opened days streak". Run once in the Supabase SQL editor; safe to re-run. Needs v11 (visits, hit()).
-- WHAT IT COUNTS: the number of consecutive Africa/Tunis days, ending today (or yesterday), on which this device OPENED the site (the once-a-day /api/hit ping).
--   Reports, votes and everything else are NOT counted, so the streak cannot reward fake reports. The server clock decides the day, the client cannot fake it.
-- WHY A NEW TABLE: visits.day is the UTC day (current_date on Supabase), so it cannot say which TUNIS day a visit belonged to (00:00-01:00 Tunis is still the
--   previous UTC day). visit_days(dev, tday) stores the Tunis day, one row per device per day, like visits. visits and every admin figure stay untouched.
-- PRIVACY: same random device id as visits, no IP, no account, no policies (RLS on, only the Worker's service key can read it), never returned to anybody else.
create table if not exists visit_days(dev text not null, tday date not null, primary key(dev,tday));
alter table visit_days enable row level security;

-- history: copy what visits already has (its UTC day, so old days can be one hour off at most; irrelevant for a streak)
insert into visit_days(dev,tday) select dev,day from visits on conflict do nothing;

-- {c: current streak (0 if the last open day is older than yesterday), b: best streak ever}
-- gaps-and-islands: tday minus its row number is constant inside a run of consecutive days.
create or replace function my_streak(p_dev text) returns json language sql stable security definer set search_path=public as $$
  with d as (select tday, tday-(row_number() over (order by tday))::int g from visit_days where dev=p_dev),
       i as (select max(tday) z, count(*)::int n from d group by g)
  select json_build_object(
    'c',coalesce((select n from i where z>=(now() at time zone 'Africa/Tunis')::date-1 order by z desc limit 1),0),
    'b',coalesce((select max(n) from i),0)) $$;

-- /api/hit now calls this ONE function: records the visit exactly as hit() always did, records the Tunis day, and returns the streak in the same answer.
create or replace function hit_streak(p_dev text, p_src text, p_sa boolean) returns json language plpgsql security definer set search_path=public as $$
declare r text;
begin
  r:=hit(p_dev,p_src,p_sa);
  if r is distinct from 'ok' then return json_build_object('r',coalesce(r,'bad')); end if;
  insert into visit_days(dev,tday) values(p_dev,(now() at time zone 'Africa/Tunis')::date) on conflict do nothing;
  return json_build_object('r','ok','st',my_streak(p_dev));
end $$;

revoke all on function my_streak(text), hit_streak(text,text,boolean) from public, anon, authenticated;
grant execute on function my_streak(text), hit_streak(text,text,boolean) to service_role;
