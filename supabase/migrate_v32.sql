-- v0.61: adaptive sighting lifetime. The site now decides client-side how long a sighting stays "fresh" (15..90 min, see adapt() in web/app.js):
-- short when many reports come in (less clutter), long when few do (less empty). For that the `live` view must send up to 90 minutes of sightings instead of 45.
-- Only the time window changes (45 -> 90 min); the per-direction cap (5), the "last 3 per line never disappear" floor and the same-train merge rule are exactly as in migrate_v25.
-- The 'reports in last 45 min' counter (live_all().n) is NOT changed. Run once in the Supabase SQL editor; safe to re-run. Needs migrate_v25.
create or replace view live as
with cand as (
  select s.id, st.line_id, s.station_id, s.dir, s.seen_at, s.up, s.down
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
select id, line_id, station_id, dir, seen_at, up, down from r where seen_at > now()-interval '90 minutes' and rn<=5
union
select id, line_id, station_id, dir, seen_at, up, down from f where rr<=3;
