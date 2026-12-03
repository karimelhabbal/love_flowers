-- Triggers on platform tables
-- Generated from the linked Supabase project by supabase/schema/dump_schema.js
-- Created only if the referenced function exists; these hook into auth.users.
-- Do not edit by hand: re-run the dump instead.

CREATE TRIGGER on_auth_user_created AFTER INSERT ON auth.users FOR EACH ROW EXECUTE FUNCTION private.handle_new_user();
