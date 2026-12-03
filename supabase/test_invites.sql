-- TEST DB ONLY (never on production). Needs migrate_v36. Re-runnable; touches only fake devices whose id starts with 'iv-'.
-- Run it in the SQL editor / psql and compare each line with the 'expect' in its label (a line that calls my_invites() in the same statement as a hit_v2() write still shows the numbers from BEFORE
-- that statement: Postgres snapshot rule, not a bug; the next line shows the new numbers).
\set ON_ERROR_STOP on
\pset tuples_only on
delete from invites where invitee like 'iv-%' or inviter like 'iv-%'; delete from inv_codes where dev like 'iv-%'; delete from visit_days where dev like 'iv-%'; delete from visits where dev like 'iv-%'; delete from sightings where dev like 'iv-%';
select '1 inviter registers code:', hit_v2('iv-inviter-0000000001','','f'::boolean,'AAAAAAAA','');
select '2 new invitee X with ref:', hit_v2('iv-invitee-x-00000001','','f'::boolean,'XXXXXXXX','AAAAAAAA');
select '   my_invites(inviter) expect n=1 v=0:', my_invites('iv-inviter-0000000001');
select '3 X again + 20 hits same day (expect still n=1):', (select count(*) from (select hit_v2('iv-invitee-x-00000001','','f'::boolean,'XXXXXXXX','AAAAAAAA') from generate_series(1,20)) z), my_invites('iv-inviter-0000000001');
select '4 self-referral (inviter opens own code), expect still n=1:', hit_v2('iv-inviter-0000000001','','f'::boolean,'AAAAAAAA','AAAAAAAA')->'iv', my_invites('iv-inviter-0000000001');
-- 5 an EXISTING device (visited yesterday) opens a link: must not register
insert into visit_days values('iv-old-user-000000001',(now() at time zone 'Africa/Tunis')::date-3);
select '5 existing device with ref, expect n=1:', hit_v2('iv-old-user-000000001','','f'::boolean,'OLDOLDOL','AAAAAAAA')->'r', my_invites('iv-inviter-0000000001');
select '6 unknown / malformed refs ignored, expect n=1:', hit_v2('iv-new-bad-ref-0000001','','f'::boolean,'BBBBBBBB','ZZZZZZZZ')->'r', hit_v2('iv-new-bad-ref-0000002','','f'::boolean,'CCCCCCCC','aaaaaaaa')->'r', hit_v2('iv-new-bad-ref-0000003','','f'::boolean,'DDDDDDDD','AAAA; drop')->'r', my_invites('iv-inviter-0000000001');
-- 7 X returns on a later day => valid
insert into visit_days values('iv-invitee-x-00000001',(now() at time zone 'Africa/Tunis')::date+1);
select '7 X came back next day, expect n=1 v=1:', my_invites('iv-inviter-0000000001');
-- 8 Y registers then sends a real report (same day) => valid; Z reports but it was hidden by votes => not valid
select '8a Y,Z register:', hit_v2('iv-invitee-y-00000001','','f'::boolean,'YYYYYYYY','AAAAAAAA')->>'r', hit_v2('iv-invitee-z-00000001','','f'::boolean,'ZZZZZZZZ','AAAAAAAA')->>'r', my_invites('iv-inviter-0000000001');
insert into sightings(dev,dir,up,down) values('iv-invitee-y-00000001','a',0,0),('iv-invitee-z-00000001','a',0,2);
select '8b after Y report (ok) and Z report (hidden), expect n=3 v=2:', my_invites('iv-inviter-0000000001');
-- 9 a code can not be stolen: other device claims AAAAAAAA => ignored
select '9 code claim by another device:', hit_v2('iv-thief-00000000001','','f'::boolean,'AAAAAAAA','')->'iv'->>'c', (select dev from inv_codes where code='AAAAAAAA');
-- 10 invitee does not see anything about the inviter; second inviter gets its own count
select '10 second inviter:', hit_v2('iv-inviter-0000000002','','f'::boolean,'BBBBBBBB','')->>'r', hit_v2('iv-invitee-w-00000001','','f'::boolean,'WWWWWWWW','BBBBBBBB')->>'r', my_invites('iv-inviter-0000000002'), my_invites('iv-nobody-0000000000');
select '11 admin_inviters:', admin_inviters();
select '12 bad dev:', hit_v2('short','','f'::boolean,'AAAAAAAA','AAAAAAAA');
select '13 old-style call without code/ref (NULLs):', hit_v2('iv-inviter-0000000001','','f'::boolean,NULL,NULL);
delete from invites where invitee like 'iv-%' or inviter like 'iv-%'; delete from inv_codes where dev like 'iv-%'; delete from visit_days where dev like 'iv-%'; delete from visits where dev like 'iv-%'; delete from sightings where dev like 'iv-%';
