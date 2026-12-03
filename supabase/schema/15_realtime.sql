-- Realtime publication
-- Generated from the linked Supabase project by supabase/schema/dump_schema.js
-- Tables the app subscribes to through Supabase Realtime.
-- Do not edit by hand: re-run the dump instead.

do $$
begin
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'notifications') then
    alter publication supabase_realtime add table public."notifications";
  end if;
end $$;
