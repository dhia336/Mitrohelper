-- v34 fix (0.64b): production never had migrate_v13, so `line_regimes` did not exist and hop_times() failed with 42P01. The table is now created here (idempotent).
-- If production also lacks typical_gaps() (the rest of v13), run archive/migrate_v13.sql too (safe to re-run), see the check query in PROGRESS 94.
create table if not exists line_regimes(line_id text primary key, since date not null);
alter table line_regimes enable row level security;
insert into line_regimes values('4','2026-11-04') on conflict do nothing;   -- owner: update this date when a line's service changes

-- v0.64: (1) hop_times(): average travel time of a train between two NEIGHBOURING stations, for the rider app's "Travel times" sheet.
--        (2) admin_installs(): how many devices run the installed app (PWA).  Run once in the Supabase SQL editor; safe to re-run. Needs v13 (line_regimes), v11 (visits).
-- HOW A HOP TIME IS MEASURED (crowd data, no timetable): a sighting A at station X and the next sighting B at the neighbouring station Y in the SAME direction,
--   0.5 to 6 minutes later, where B is the first sighting at Y after A and A is the last sighting at X before B (mutual nearest = very likely the same train).
--   Pairs from different riders count too (a rider on the train and a rider on the platform report the same train). Hidden sightings (down-up>=2) and data from before a
--   line's schedule change (line_regimes) are ignored. Buses are skipped. The two directions are pooled (same track, same distance).
--   A segment is published only with >= 5 pairs on >= 2 different days; the app shows the median (50 % of pairs fall between a and b).
--   Known bias: the same-train merge (report()) keeps the newest of two close sightings, which can shift a time by a minute at most.
create or replace function hop_times() returns json language sql stable security definer set search_path=public as $$
  with seg as (
    select s.line_id, s.id f, lead(s.id) over (partition by s.line_id order by s.pos) t
    from stations s join lines l on l.id=s.line_id where l.kind is distinct from 'bus'),
  dseg as (
    select line_id, f, t, 'a'::char(1) d, f frm, t too from seg where t is not null
    union all select line_id, f, t, 'b'::char(1), t, f from seg where t is not null),
  ev as (
    select s.station_id, s.dir, s.seen_at, (s.seen_at at time zone 'Africa/Tunis')::date dy
    from sightings s join stations st on st.id=s.station_id left join line_regimes r on r.line_id=st.line_id
    where s.seen_at>now()-interval '60 days' and s.down-s.up<2 and (r.since is null or (s.seen_at at time zone 'Africa/Tunis')::date>=r.since)),
  pr as (
    select ds.line_id, ds.f, ds.t, a.dy, extract(epoch from (b.seen_at-a.seen_at))/60 mins
    from dseg ds
    join ev a on a.station_id=ds.frm and a.dir=ds.d
    cross join lateral (select e.seen_at from ev e where e.station_id=ds.too and e.dir=ds.d
                        and e.seen_at>a.seen_at+interval '30 seconds' and e.seen_at<=a.seen_at+interval '6 minutes'
                        order by e.seen_at limit 1) b
    where not exists (select 1 from ev x where x.station_id=ds.frm and x.dir=ds.d and x.seen_at>a.seen_at and x.seen_at<b.seen_at)),
  r as (
    select line_id, f, t, count(*)::int n, count(distinct dy)::int days,
           round((percentile_cont(.25) within group (order by mins))::numeric,1) a,
           round((percentile_cont(.5)  within group (order by mins))::numeric,1) m,
           round((percentile_cont(.75) within group (order by mins))::numeric,1) b
    from pr group by line_id, f, t)
  select json_build_object('rows',coalesce((select json_agg(json_build_object('l',line_id,'f',f,'t',t,'n',n,'a',a,'m',m,'b',b) order by line_id,f) from r where n>=5 and days>=2),'[]'::json)) $$;

-- admin: devices that opened the app in "installed" (standalone) mode. Honest limits: an install that was never opened as an app is invisible,
-- an uninstall is invisible, and visits only exist since the day tracking started ('since').
create or replace function admin_installs() returns json language sql stable security definer set search_path=public as $$
  with fi as (select dev, min(day) fd from visits where standalone group by dev)
  select json_build_object(
    'total',(select count(*) from fi),
    'seen',(select count(distinct dev) from visits),
    'active7',(select count(distinct dev) from visits where standalone and day>=current_date-6),
    'active30',(select count(distinct dev) from visits where standalone and day>=current_date-29),
    'new7',(select count(*) from fi where fd>=current_date-6),
    'new30',(select count(*) from fi where fd>=current_date-29),
    'since',(select min(day) from visits),
    'daily',(select coalesce(json_agg(json_build_object('d',g.d,'new',(select count(*) from fi where fd=g.d),
               'act',(select count(distinct dev) from visits v where v.standalone and v.day=g.d)) order by g.d),'[]'::json)
             from generate_series(current_date-13,current_date,interval '1 day') as x(g0), lateral (select x.g0::date d) g)) $$;

revoke all on function hop_times(), admin_installs() from public, anon, authenticated;
grant execute on function hop_times(), admin_installs() to service_role;
