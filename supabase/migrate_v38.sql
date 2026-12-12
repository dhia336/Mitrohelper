-- v0.71: (1) travel times kept (hop_times from v34 stays). (2) admin_perf(): last 24 h vs daily averages. (3) admin_insights: p_days = 0 means "since the first report", slots of 1/5/10/15/30/60 minutes. Safe to re-run.

create or replace function admin_perf() returns json language sql stable security definer set search_path=public as $$
with w as (select k, x.rep, x.dv, x.cf from generate_series(0,30) k,
  lateral (select count(*) rep, count(distinct s.dev) dv, coalesce(sum(s.up),0) cf from sightings s
           where s.seen_at>now()-make_interval(days=>k+1) and s.seen_at<=now()-make_interval(days=>k)) x),
vd as (select day d, count(*) n from visits group by 1),
first_s as (select greatest(1, extract(epoch from (now()-interval '1 day' - coalesce(min(seen_at), now()-interval '2 days')))/86400) dd from sightings),
m as (
  select 'reports' k, max(rep) filter (where k=0) cur, max(rep) filter (where k=1) prev, avg(rep) filter (where k between 1 and 7) a7, avg(rep) filter (where k between 1 and 30) a30,
         (select count(*) from sightings where seen_at<=now()-interval '1 day')/(select dd from first_s) aall,
         sum(rep) filter (where k<=6) w7, sum(rep) filter (where k between 7 and 13) pw7 from w
  union all
  select 'reporters', max(dv) filter (where k=0), max(dv) filter (where k=1), avg(dv) filter (where k between 1 and 7), avg(dv) filter (where k between 1 and 30), null,
         null, null from w
  union all
  select 'confirms', max(cf) filter (where k=0), max(cf) filter (where k=1), avg(cf) filter (where k between 1 and 7), avg(cf) filter (where k between 1 and 30), null,
         sum(cf) filter (where k<=6), sum(cf) filter (where k between 7 and 13) from w
  union all
  select 'visitors',
    (select coalesce(sum(n),0) from vd where d=current_date), (select coalesce(sum(n),0) from vd where d=current_date-1),
    (select coalesce(sum(n),0)/7.0 from vd where d between current_date-7 and current_date-1),
    (select coalesce(sum(n),0)/30.0 from vd where d between current_date-30 and current_date-1),
    (select coalesce(sum(n),0)::numeric/greatest(1, current_date-(select min(d) from vd)) from vd where d<current_date),
    (select coalesce(sum(n),0) from vd where d>=current_date-6), (select coalesce(sum(n),0) from vd where d between current_date-13 and current_date-7)
)
select json_build_object(
  'rows', (select json_agg(json_build_object('k',k,'cur',cur,'prev',prev,'a7',round(a7,1),'a30',round(a30,1),'aall',round(aall,1),'w7',w7,'pw7',pw7)) from m),
  'hr', (select json_agg(json_build_object('h',h,'n',coalesce(c.n,0),'a7',round(coalesce(c.a,0),1)) order by h) from generate_series(0,23) h
         left join (select extract(hour from seen_at at time zone 'Africa/Tunis')::int hh,
                           count(*) filter (where seen_at>now()-interval '24 hours') n,
                           count(*) filter (where seen_at<=now()-interval '24 hours')/7.0 a
                    from sightings where seen_at>now()-interval '8 days' group by 1) c on c.hh=h)
) $$;
revoke all on function admin_perf() from public, anon, authenticated;
grant execute on function admin_perf() to service_role;

-- insights: copy of v28 with p_days=0 (since the first report) and more slot sizes
drop function if exists admin_insights(int,int);
create or replace function admin_insights(p_days int, p_bucket int default 15) returns json
language plpgsql stable security definer set search_path=public as $$
declare v_to date := (now() at time zone 'Africa/Tunis')::date - 1; v_days int; v_b int := case when p_bucket in (1,5,10,15,30,60) then p_bucket else 15 end; v_from date; r json;
begin
  if coalesce(p_days,21) = 0 then v_days := greatest(1, v_to - coalesce((select min((seen_at at time zone 'Africa/Tunis')::date) from sightings), v_to) + 1); else v_days := greatest(7, least(p_days, 3650)); end if;
  v_from := v_to - (v_days-1);
  with base as (
    select st.line_id lid, st.ar st_ar, s.dir,
           (s.seen_at at time zone 'Africa/Tunis')::date d,
           extract(hour from s.seen_at at time zone 'Africa/Tunis')::int h,
           ((extract(hour from s.seen_at at time zone 'Africa/Tunis')::int*60 + extract(minute from s.seen_at at time zone 'Africa/Tunis')::int) / v_b) * v_b m,
           1 + least(coalesce(s.up,0), 2) w,
           (extract(isodow from s.seen_at at time zone 'Africa/Tunis') >= 6) we
    from sightings s join stations st on st.id=s.station_id
    where s.seen_at >= (v_from::timestamp at time zone 'Africa/Tunis')
      and s.seen_at <  ((v_to+1)::timestamp at time zone 'Africa/Tunis')
      and coalesce(s.down,0) <= coalesce(s.up,0)
      and not exists (select 1 from banned b where b.k in (s.dev, s.ip))
  ), hrs as (
    select lid, we, h, sum(w)::int c from base where h between 6 and 22 group by 1,2,3
  ), rep as (
    select lid, we, st_ar, dir, m, count(distinct d) dd, sum(w)::int nn from base where h between 6 and 22 group by 1,2,3,4,5 having count(distinct d) >= 2
  ), repr as (
    select *, row_number() over (partition by lid, we order by dd desc, nn desc, m, st_ar) rn from rep
  )
  select json_build_object(
    'from', v_from, 'to', v_to, 'days', v_days, 'bucket', v_b, 'since', coalesce(p_days,21)=0,
    'wd_days', (select count(*) from generate_series(v_from::timestamp, v_to::timestamp, interval '1 day') g where extract(isodow from g) < 6),
    'we_days', (select count(*) from generate_series(v_from::timestamp, v_to::timestamp, interval '1 day') g where extract(isodow from g) >= 6),
    'lines', (select coalesce(json_agg(x order by x.sort), '[]'::json) from (
      select l.id, l.color, l.sort,
        (select ar from stations where line_id=l.id order by pos desc limit 1) a,
        (select ar from stations where line_id=l.id order by pos asc  limit 1) b,
        (select count(*) from base where lid=l.id) n,
        (select coalesce(json_object_agg(h, c), '{}'::json) from hrs where lid=l.id and not we) hw,
        (select coalesce(json_object_agg(h, c), '{}'::json) from hrs where lid=l.id and we) he,
        (select coalesce(json_agg(json_build_object('st',st_ar,'dir',dir,'m',m,'dd',dd,'nn',nn) order by rn), '[]'::json) from repr where lid=l.id and not we and rn<=8) rw,
        (select coalesce(json_agg(json_build_object('st',st_ar,'dir',dir,'m',m,'dd',dd,'nn',nn) order by rn), '[]'::json) from repr where lid=l.id and we and rn<=3) re
      from lines l) x)
  ) into r;
  return r;
end $$;
revoke all on function admin_insights(int,int) from public, anon, authenticated;
grant execute on function admin_insights(int,int) to service_role;
