-- v0.59: a rider who reports a SIGHTING at the station where they are marked "waiting" stops waiting (the train came).
-- A trigger on sightings, so it works whatever version of report() is installed (report() is not touched). Safe to re-run. Needs migrate_v30.sql.
create or replace function waiting_on_sighting() returns trigger language plpgsql security definer set search_path=public as $$
begin
  delete from waiting where dev=new.dev and station_id=new.station_id;
  return new;
end $$;
revoke all on function waiting_on_sighting() from public, anon, authenticated;
drop trigger if exists sightings_clear_waiting on sightings;
create trigger sightings_clear_waiting after insert on sightings for each row execute function waiting_on_sighting();
