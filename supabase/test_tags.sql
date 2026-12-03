-- TEST DB ONLY (never production): scenario script for migrate_v37 (tags on a sighting). Run it in the SQL editor of the TEST project AFTER migrate_v37.sql.
-- It uses its own devices (tagtest-...) and station rows, removes its own sightings first and last, and prints one row per check: result = PASS or FAIL.
-- Not part of rebuild_test_db.sql. A bit mask: 1 crowded, 2 empty, 4 old train, 8 new train.
delete from sightings where dev like 'tagtest-%';
create temp table res(n serial, label text, got text, want text, result text);
create or replace function pg_temp.chk(l text, g text, w text) returns void language sql as $$ insert into res(label,got,want,result) values(l,g,w,case when g is not distinct from w then 'PASS' else 'FAIL' end) $$;
create or replace function pg_temp.age(p_dev text, p_min int) returns void language sql as $$ update sightings set seen_at=seen_at-make_interval(mins=>p_min) where dev=p_dev $$;

do $$
declare s1 int; s2 int; r text; t int;
begin
  select id into s1 from stations where line_id='1' order by pos offset 2 limit 1;
  select id into s2 from stations where line_id='1' order by pos offset 6 limit 1;

  -- 1 old-style call (4 arguments) still works and stores 0
  perform pg_temp.chk('4-arg call ok', report(s1,'a','tagtest-dev-0000001','1.1.1.1'), 'ok');
  perform pg_temp.chk('4-arg call stores 0', (select tags::text from sightings where dev='tagtest-dev-0000001'), '0');
  perform pg_temp.age('tagtest-dev-0000001', 10);
  delete from sightings where dev='tagtest-dev-0000001';

  -- 2 invalid values are refused with 'bad' and store nothing (3 = crowded+empty, 12 = old+new, 7, 15, 16, -1, null)
  foreach t in array array[3,12,7,15,16,-1] loop
    perform pg_temp.chk('invalid '||t||' -> bad', report(s1,'a','tagtest-dev-0000002','2.2.2.2',t), 'bad');
  end loop;
  perform pg_temp.chk('invalid null -> bad', report(s1,'a','tagtest-dev-0000002','2.2.2.2',null), 'bad');
  perform pg_temp.chk('invalid values stored nothing', (select count(*)::text from sightings where dev='tagtest-dev-0000002'), '0');
  perform pg_temp.chk('invalid values did not use the rate limit', report(s1,'a','tagtest-dev-0000002','2.2.2.2',5), 'ok');   -- a refused call must not make the next one "slow"
  perform pg_temp.chk('valid 5 (crowded+old) stored', (select tags::text from sightings where dev='tagtest-dev-0000002'), '5');

  -- 3 the table itself refuses impossible values
  begin insert into sightings(station_id,dir,dev,ip,tags) values(s1,'a','tagtest-x',null,3); perform pg_temp.chk('table check refuses 3','inserted','refused'); exception when check_violation then perform pg_temp.chk('table check refuses 3','refused','refused'); end;
  begin insert into sightings(station_id,dir,dev,ip,tags) values(s1,'a','tagtest-x',null,16); perform pg_temp.chk('table check refuses 16','inserted','refused'); exception when check_violation then perform pg_temp.chk('table check refuses 16','refused','refused'); end;

  -- 4 same-train merge by another device: crowded+old (5) then "new" (8) => crowded + new = 9
  perform pg_temp.chk('merge B (new train) ok', report(s1,'a','tagtest-dev-0000003','3.3.3.3',8), 'ok');
  perform pg_temp.chk('merge: one sighting left', (select count(*)::text from sightings where station_id=s1 and dir='a' and dev like 'tagtest-%'), '1');
  perform pg_temp.chk('merge: crowded kept, old replaced by new = 9', (select tags::text from sightings where station_id=s1 and dir='a' and dev like 'tagtest-%'), '9');
  perform pg_temp.chk('merge: counted as +1 confirmation', (select up::text from sightings where station_id=s1 and dir='a' and dev like 'tagtest-%'), '1');
  -- C says empty (2): replaces crowded, keeps new => 10
  perform pg_temp.chk('merge C (empty) ok', report(s1,'a','tagtest-dev-0000004','4.4.4.4',2), 'ok');
  perform pg_temp.chk('merge: empty replaces crowded, new kept = 10', (select tags::text from sightings where station_id=s1 and dir='a' and dev like 'tagtest-%'), '10');
  -- D sends no tag: nothing is erased
  perform pg_temp.chk('merge D (no tag) ok', report(s1,'a','tagtest-dev-0000005','5.5.5.5'), 'ok');
  perform pg_temp.chk('merge: no tag keeps 10', (select tags::text from sightings where station_id=s1 and dir='a' and dev like 'tagtest-%'), '10');
  perform pg_temp.chk('merge: still one sighting, 3 confirmations', (select count(*)::text||'/'||max(up)::text from sightings where station_id=s1 and dir='a' and dev like 'tagtest-%'), '1/3');
  -- E sends only old (4): the pair crowded/empty keeps empty, the pair old/new becomes old => 6
  perform pg_temp.chk('merge E (old only) ok', report(s1,'a','tagtest-dev-0000006','6.6.6.6',4), 'ok');
  perform pg_temp.chk('merge: empty kept, old replaces new = 6', (select tags::text from sightings where station_id=s1 and dir='a' and dev like 'tagtest-%'), '6');

  -- 5 the SAME device reporting the same train again (after the 2 minute wait): replaced, tag kept when the second report has none, no +1
  perform pg_temp.age('tagtest-dev-0000006', 3);
  perform pg_temp.chk('same device again ok', report(s1,'a','tagtest-dev-0000006','6.6.6.6'), 'ok');
  perform pg_temp.chk('same device again: still 6 and no extra confirmation', (select tags::text||'/'||up::text from sightings where station_id=s1 and dir='a' and dev like 'tagtest-%' and seen_at>now()-interval '1 minute'), '6/4');
  -- 6 rate limit unchanged: the same device again right away is 'slow', tags do not bypass it
  perform pg_temp.chk('2 min rule still applies with tags', report(s1,'a','tagtest-dev-0000006','6.6.6.6',1), 'slow');

  -- 7 direction 'x': one sighting per direction, both carry the tags
  perform pg_temp.chk('direction x with tags ok', report(s2,'x','tagtest-dev-0000007','7.7.7.7',9), 'ok');
  perform pg_temp.chk('direction x: two sightings, both 9', (select count(*)::text||'/'||min(tags)::text||'/'||max(tags)::text from sightings where station_id=s2 and dev='tagtest-dev-0000007'), '2/9/9');

  -- 8 different station = separate sighting, own tags
  perform pg_temp.age('tagtest-dev-0000007', 1);
  perform pg_temp.chk('other station ok', report(s2,'a','tagtest-dev-0000008','8.8.8.8',1), 'ok');
  perform pg_temp.chk('merge on station 2 dir a: 9 + crowded = 9', (select tags::text from sightings where station_id=s2 and dir='a' and dev like 'tagtest-%'), '9');
  perform pg_temp.chk('dir b of station 2 untouched = 9', (select tags::text from sightings where station_id=s2 and dir='b' and dev like 'tagtest-%'), '9');

  -- 9 votes moved with the merge still count (the old reporter cannot vote again)
  perform pg_temp.chk('votes survive merges', (select count(*)::text from votes v join sightings s on s.id=v.sighting_id where s.station_id=s1 and s.dir='a' and s.dev like 'tagtest-%'), '4');  -- 4 other reporters merged in; the same-device replacement adds no vote

  -- 10 live view and live_all carry the column
  perform pg_temp.chk('live view has tags', (select tags::text from live where station_id=s1 and dir='a' and id=(select id from sightings where station_id=s1 and dir='a' and dev like 'tagtest-%' order by id desc limit 1)), '6');
  perform pg_temp.chk('live_all() json has tags', (select (e->>'tags') from json_array_elements(live_all()->'s') e where (e->>'station_id')::int=s1 and e->>'dir'='a' limit 1), '6');
  -- 11 admin_recent rows have tags
  perform pg_temp.chk('admin_recent has tags', (select (e->>'tags') from json_array_elements(admin_recent(20,null,null,null,'tagtest-dev-0000007')->'rows') e where e->>'dir'='b' limit 1), '9');  -- its dir a row was merged away by device 8
  -- 12 a banned device is still refused before anything else, with or without a tag
  insert into banned(k) values('tagtest-dev-0000009') on conflict do nothing;
  perform pg_temp.chk('banned device refused', report(s2,'a','tagtest-dev-0000009','9.9.9.9',1), 'bad');
  delete from banned where k='tagtest-dev-0000009';
end $$;

select n, label, got, want, result from res order by n;
select case when count(*) filter (where result='FAIL')=0 then 'ALL '||count(*)||' CHECKS PASS' else count(*) filter (where result='FAIL')||' FAILED' end as summary from res;
delete from sightings where dev like 'tagtest-%';
