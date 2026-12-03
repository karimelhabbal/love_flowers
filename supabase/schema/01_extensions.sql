-- Extensions
-- Generated from the linked Supabase project by supabase/schema/dump_schema.js
-- Extensions required by the schema. pg_net powers the FCM trigger.
-- Do not edit by hand: re-run the dump instead.

create extension if not exists "pg_net" with schema "extensions";
create extension if not exists "pg_stat_statements" with schema "extensions";
create extension if not exists "pgcrypto" with schema "extensions";
create extension if not exists "supabase_vault" with schema "vault";
create extension if not exists "uuid-ossp" with schema "extensions";
