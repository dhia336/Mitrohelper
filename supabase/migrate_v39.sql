-- v0.75: weak devices (lite mode). One row per device that reported lite mode; admin_lite() compares it with all devices seen (visits). Run once in the Supabase SQL editor; safe to re-run.
create table if not exists lite_devices(dev text primary key, why text not null default '', first_seen date not null default current_date, last_seen date not null default current_date);
alter table lite_devices enable row level security; -- no policies: anon cannot read or write
create or replace function mark_lite(p_dev text, p_why text) returns text language plpgsql security definer set search_path=public as $$
begin insert into lite_devices(dev,why) values(p_dev,left(coalesce(p_why,''),30)) on conflict(dev) do update set why=excluded.why, last_seen=current_date; return 'ok'; end $$;
create or replace function admin_lite() returns json language sql stable security definer set search_path=public as $$
  select json_build_object(
    'total',(select count(*) from lite_devices),
    'seen',(select count(distinct dev) from visits),
    'since',(select min(day) from visits),
    'new7',(select count(*) from lite_devices where first_seen>=current_date-6),
    'active7',(select count(*) from lite_devices where last_seen>=current_date-6),
    'save',(select count(*) from lite_devices where why ~ '(^|,)save(,|$)'),
    'g2',(select count(*) from lite_devices where why ~ '(^|,)2g(,|$)'),
    'mem',(select count(*) from lite_devices where why ~ '(^|,)mem(,|$)'),
    'cpu',(select count(*) from lite_devices where why ~ '(^|,)cpu(,|$)')) $$;
revoke all on function mark_lite(text,text), admin_lite() from public, anon, authenticated;
grant execute on function mark_lite(text,text), admin_lite() to service_role;
notify pgrst, 'reload schema';
