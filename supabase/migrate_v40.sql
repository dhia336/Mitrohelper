-- v0.77: admin_perf() compares with the SAME WEEKDAY and time of day over the last 4 weeks
-- (the rolling 24 h window shifted by 7, 14, 21, 28 days), and the Visitors row is prorated:
-- expected visitors so far = average full-day visitors on the same weekdays x the share of those
-- days' reports that had already happened at this time of day (UTC clock, same as visits.day).
-- New row fields: sd (same-weekday baseline, 1 decimal), sdn (how many of the 4 weeks had data).
-- A week counts only if the whole shifted window lies after the first report / first visit.
-- Other columns (prev 24 h, avg 7 d, avg 30 d, avg all, 7 d total, vs prev 7 d) are unchanged.
-- Hourly chart: 'a7' is now the same-weekday average per Tunis hour (kept key name for the page). Safe to re-run.

create or replace function admin_perf() returns json language sql stable security definer set search_path=public as $$
with w as (select k, x.rep, x.dv, x.cf from generate_series(0,30) k,
  lateral (select count(*) rep, count(distinct s.dev) dv, coalesce(sum(s.up),0) cf from sightings s
           where s.seen_at>now()-make_interval(days=>k+1) and s.seen_at<=now()-make_interval(days=>k)) x),
okw as (select k from generate_series(1,4) k where now()-make_interval(days=>7*k+1) >= (select min(seen_at) from sightings)),
sw as (select o.k, x.rep, x.dv, x.cf from okw o,
  lateral (select count(*) rep, count(distinct s.dev) dv, coalesce(sum(s.up),0) cf from sightings s
           where s.seen_at>now()-make_interval(days=>7*o.k+1) and s.seen_at<=now()-make_interval(days=>7*o.k)) x),
vd as (select day d, count(*) n from visits group by 1),
vk as (select k, current_date-7*k d from generate_series(1,4) k where current_date-7*k >= (select min(d) from vd)),
vavg as (select count(*) wk, sum(coalesce(vd.n,0))::numeric/nullif(count(*),0) full_avg from vk left join vd on vd.d=vk.d),
fr as (select (count(*) filter (where (s.seen_at at time zone 'UTC')::time < (now() at time zone 'UTC')::time))::numeric/nullif(count(*),0) f
       from sightings s where s.seen_at>now()-interval '29 days' and (s.seen_at at time zone 'UTC')::date in (select d from vk)),
first_s as (select greatest(1, extract(epoch from (now()-interval '1 day' - coalesce(min(seen_at), now()-interval '2 days')))/86400) dd from sightings),
m as (
  select 'reports' k, max(rep) filter (where k=0) cur, max(rep) filter (where k=1) prev, avg(rep) filter (where k between 1 and 7) a7, avg(rep) filter (where k between 1 and 30) a30,
         (select count(*) from sightings where seen_at<=now()-interval '1 day')/(select dd from first_s) aall,
         sum(rep) filter (where k<=6) w7, sum(rep) filter (where k between 7 and 13) pw7,
         (select avg(rep) from sw) sd, (select count(*) from sw) sdn from w
  union all
  select 'reporters', max(dv) filter (where k=0), max(dv) filter (where k=1), avg(dv) filter (where k between 1 and 7), avg(dv) filter (where k between 1 and 30), null,
         null, null, (select avg(dv) from sw), (select count(*) from sw) from w
  union all
  select 'confirms', max(cf) filter (where k=0), max(cf) filter (where k=1), avg(cf) filter (where k between 1 and 7), avg(cf) filter (where k between 1 and 30), null,
         sum(cf) filter (where k<=6), sum(cf) filter (where k between 7 and 13), (select avg(cf) from sw), (select count(*) from sw) from w
  union all
  select 'visitors',
    (select coalesce(sum(n),0) from vd where d=current_date), (select coalesce(sum(n),0) from vd where d=current_date-1),
    (select coalesce(sum(n),0)/7.0 from vd where d between current_date-7 and current_date-1),
    (select coalesce(sum(n),0)/30.0 from vd where d between current_date-30 and current_date-1),
    (select coalesce(sum(n),0)::numeric/greatest(1, current_date-(select min(d) from vd)) from vd where d<current_date),
    (select coalesce(sum(n),0) from vd where d>=current_date-6), (select coalesce(sum(n),0) from vd where d between current_date-13 and current_date-7),
    (select full_avg*(select f from fr) from vavg), (select wk from vavg)
)
select json_build_object(
  'rows', (select json_agg(json_build_object('k',k,'cur',cur,'prev',prev,'a7',round(a7,1),'a30',round(a30,1),'aall',round(aall,1),'w7',w7,'pw7',pw7,'sd',round(sd,1),'sdn',sdn)) from m),
  'dow', to_char(now() at time zone 'Africa/Tunis','FMDay'),
  'hr', (select json_agg(json_build_object('h',h,'n',coalesce(c.n,0),'a7',round(coalesce(d.a,0),1)) order by h) from generate_series(0,23) h
         left join (select extract(hour from seen_at at time zone 'Africa/Tunis')::int hh, count(*) n
                    from sightings where seen_at>now()-interval '24 hours' group by 1) c on c.hh=h
         left join (select extract(hour from s.seen_at at time zone 'Africa/Tunis')::int hh, count(*)::numeric/(select greatest(1,count(*)) from okw) a
                    from okw o join sightings s on s.seen_at>now()-make_interval(days=>7*o.k+1) and s.seen_at<=now()-make_interval(days=>7*o.k) group by 1) d on d.hh=h)
) $$;
revoke all on function admin_perf() from public, anon, authenticated;
grant execute on function admin_perf() to service_role;
