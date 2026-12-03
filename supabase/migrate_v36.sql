-- v0.66 (migrate_v36): personal invite links  https://<site>/?r=CODE.  Run once in the Supabase SQL editor (test project first); safe to re-run.
-- NEEDS: migrate_v35 (visit_days, hit_streak), v11 (visits), sightings(dev,up,down).  Run it BEFORE deploying the Worker v0.66.
-- HOW IT WORKS
--  * The Worker computes each device's code = first 8 symbols of HMAC-SHA256(secret, device id) (alphabet without I and O). The device id never appears in a link and cannot be
--    recovered from the code. The Worker sends the code on the daily visit; inv_codes remembers code -> device so a link can be resolved. A code stays valid forever, even if the
--    Worker secret is rotated later (old codes stay in the table, a device may then have two).
--  * An invite is REGISTERED only when a brand-new device (no visit on any earlier Tunis day) opens its first visit with ?r=CODE, the code exists, and it is not its own code.
--    invitee is the primary key of invites => one device is counted once, whatever the number of clicks. Devices that already used the site are never registered.
--  * An invite is VALID when the invited device has a visit on a LATER Tunis day than its first day, OR has sent a report that was not hidden by votes (down-up<2).
--    Validity is computed when asked (nothing to update, nothing can get stuck).  A private tab is a new device that never comes back, so it stays pending unless it reports.
-- PRIVACY: the table links two random device ids, no IP, never shown publicly; a person only gets their own count, the admin page only gets invite codes and numbers.
create table if not exists inv_codes(code text primary key, dev text not null);
create index if not exists inv_codes_dev on inv_codes(dev);
create table if not exists invites(invitee text primary key, inviter text not null, first_day date not null);
create index if not exists invites_inviter on invites(inviter);
alter table inv_codes enable row level security;
alter table invites enable row level security;

-- {n: invites registered, v: valid invites} of one inviter
create or replace function my_invites(p_dev text) returns json language sql stable security definer set search_path=public as $$
  select json_build_object('n',count(*)::int,'v',(count(*) filter (where ok))::int) from (
    select exists(select 1 from visit_days d where d.dev=i.invitee and d.tday>i.first_day)
        or exists(select 1 from sightings s where s.dev=i.invitee and s.down-s.up<2) as ok
    from invites i where i.inviter=p_dev) x $$;

-- the daily visit: everything hit_streak() does, plus remembers this device's code, registers an invite if p_ref is a valid foreign code, and returns {r, st:{c,b}, iv:{c:own code, v:valid invites}}
create or replace function hit_v2(p_dev text, p_src text, p_sa boolean, p_code text, p_ref text) returns json language plpgsql security definer set search_path=public as $$
declare r json; t date:=(now() at time zone 'Africa/Tunis')::date; inv text;
begin
  r:=hit_streak(p_dev,p_src,p_sa);
  if r->>'r' is distinct from 'ok' then return r; end if;
  if p_code ~ '^[A-HJ-NP-Z2-9]{8}$' then insert into inv_codes(code,dev) values(p_code,p_dev) on conflict do nothing; end if;
  if p_ref ~ '^[A-HJ-NP-Z2-9]{8}$' then
    select dev into inv from inv_codes where code=p_ref;
    if inv is not null and inv<>p_dev and not exists(select 1 from visit_days where dev=p_dev and tday<t) then
      insert into invites(invitee,inviter,first_day) values(p_dev,inv,t) on conflict do nothing;
    end if;
  end if;
  return json_build_object('r','ok','st',r->'st','iv',json_build_object('c',p_code,'v',(my_invites(p_dev)->>'v')::int));
end $$;

-- admin: totals + top 15 inviters by VALID invites (invite code, registered, valid, valid because they sent a report, last invite day). No device ids.
create or replace function admin_inviters() returns json language sql stable security definer set search_path=public as $$
  with v as (select i.inviter, i.first_day,
               exists(select 1 from visit_days d where d.dev=i.invitee and d.tday>i.first_day) back,
               exists(select 1 from sightings s where s.dev=i.invitee and s.down-s.up<2) rep from invites i),
       g as (select inviter, count(*)::int n, (count(*) filter (where back or rep))::int v, (count(*) filter (where rep))::int r, max(first_day) last from v group by inviter)
  select json_build_object('total',(select count(*) from invites),'valid',(select count(*) from v where back or rep),'inviters',(select count(*) from g),
    'top',coalesce((select json_agg(x) from (select (select min(code) from inv_codes c where c.dev=g.inviter) code, n, v, r, last from g order by v desc, n desc, last desc limit 15) x),'[]'::json)) $$;

revoke all on function my_invites(text), hit_v2(text,text,boolean,text,text), admin_inviters() from public, anon, authenticated;
grant execute on function my_invites(text), hit_v2(text,text,boolean,text,text), admin_inviters() to service_role;
