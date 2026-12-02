-- TEST DB ONLY (never on production). Needs migrate_v35. Safe to re-run: it deletes and recreates its own fake devices (dev ids start with 'streak-test-').
-- Days are relative to today (Tunis), so it works on any date. It only writes visit_days; real visitors and all other tables are untouched.
delete from visit_days where dev like 'streak-test-%';
insert into visit_days(dev,tday)
select d.dev,(now() at time zone 'Africa/Tunis')::date-o
from (values
  ('streak-test-a-today7', array[0,1,2,3,4,5,6]),
  ('streak-test-b-yest4',  array[1,2,3,4]),
  ('streak-test-c-broken', array[2,3,4,5,6,7,8,9,10,11]),
  ('streak-test-d-to3',    array[1,2]),
  ('streak-test-e-best15', array[0,1,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19]),
  ('streak-test-f-to14',   array[1,2,3,4,5,6,7,8,9,10,11,12,13])
) d(dev,offs), unnest(d.offs) o;

-- EXPECTED (c = current streak, b = best ever)           BEFORE opening today -> AFTER opening today
--   a-today7   : opened today already, 7 days            c=7 b=7              -> c=7  b=7   chip 7
--   b-yest4    : last open was yesterday, 4 days         c=4 b=4              -> c=5  b=5   chip 5
--   c-broken   : last open 2 days ago, run of 10         c=0 b=10             -> c=1  b=10  chip hidden (streak 1)
--   d-to3      : yesterday + day before                  c=2 b=2              -> c=3  b=3   chip 3 + milestone toast
--   e-best15   : today+yesterday, old run of 15          c=2 b=15             -> c=2  b=15  chip 2, tap shows 'Best: 15'
--   f-to14     : 13 days ending yesterday                c=13 b=13            -> c=14 b=14  chip 14 + milestone toast
select dev, my_streak(dev) as before_open from (select distinct dev from visit_days where dev like 'streak-test-%') x order by dev;

-- To simulate "this device opens the site today" from SQL (what /api/hit does), run for example:
--   select hit_streak('streak-test-d-to3','',false);      -- expect {"r":"ok","st":{"c":3,"b":3}}
-- Clean up when finished:
--   delete from visit_days where dev like 'streak-test-%';  delete from visits where dev like 'streak-test-%';
