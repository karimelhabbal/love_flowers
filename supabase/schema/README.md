# Database schema snapshot

The live Supabase project (`kdkgkkoscqexgegrukez`, region `eu-west-1`, PostgreSQL
17.12) is the source of truth for this schema. The files in this directory are a
faithful, ordered dump of it, generated from `pg_catalog` — not hand written.

Why this exists: `supabase/migrations/` only contains the changes made since
2026-11-24. The base schema (tables, RLS, RPCs) predates it, so before this
snapshot the repository could not rebuild the database at all.

## Files

| File | Contents |
| --- | --- |
| `01_extensions.sql` | Required extensions (`pgcrypto`, `uuid-ossp`, `pg_net`, `pg_stat_statements`, `supabase_vault`) |
| `02_schemas.sql` | `public`, `private`, `extensions` |
| `03_enums.sql` | `order_status`, `payment_method`, `payment_status`, `product_type`, `user_role` |
| `04_tables.sql` | All 33 tables with column order, defaults, identity and generated columns |
| `05_constraints.sql` | Primary keys, unique and check constraints (120) |
| `06_foreign_keys.sql` | Foreign keys (53), emitted after all tables exist |
| `07_indexes.sql` | Indexes not backed by a constraint (49) |
| `08_functions.sql` | 15 functions: trigger functions, `private.*` helpers and `public.*` RPCs |
| `09_views.sql` | Views. Empty today; `admin_product_costs` appears once `20261203150000_restrict_product_cost.sql` is applied |
| `10_triggers.sql` | Triggers on application tables (21) |
| `11_rls_policies.sql` | `enable row level security` plus all 82 policies |
| `12_grants.sql` | Schema, table, column, function and default privileges |
| `13_storage.sql` | `storage.buckets` rows and `storage.objects` policies |
| `14_platform_triggers.sql` | Application triggers that live on platform tables (`auth.users`) |
| `15_realtime.sql` | Tables added to the `supabase_realtime` publication |
| `16_comments.sql` | Table and column comments |

Apply them in filename order. Later files depend on earlier ones: policies call
`private.is_admin()`, triggers call functions, and grants reference objects.

## Regenerating

The dump needs a database connection, nothing else. Docker is not required.

```bash
# 1. Temporary credentials for the linked project (read-only login role).
npx supabase db dump --dry-run --remote
#    -> prints PGHOST / PGUSER / PGPASSWORD

# 2. Run the introspection. Every query is a SELECT.
PGHOST=... PGPORT=5432 PGUSER=... PGPASSWORD=... PGDATABASE=postgres \
  PGSSLMODE=require node supabase/schema/dump_schema.js supabase/schema
```

The login password rotates, so re-read it before each run. `PGSSLMODE` also
switches the script to an unverified TLS channel, which the pooler needs.

## Verifying the snapshot

```bash
npm install @electric-sql/pglite          # dev-only, not vendored
PGLITE_ROOT=<dir with node_modules> node supabase/schema/verify_rebuild.js

# Also replay every pending migration (>= 20261203150000) on the throwaway copy
# and assert the resulting privileges.
PGLITE_ROOT=<dir with node_modules> node supabase/schema/verify_rebuild.js --with-migration
```

`verify_rebuild.js` creates the platform stubs the application depends on
(`auth.users`, `auth.uid()`, `storage.buckets`, `storage.objects`,
`vault.decrypted_secrets`, `net.http_post`, the `anon`/`authenticated`/
`service_role`/`supabase_admin` roles and the `supabase_realtime` publication),
then executes every file in order and reports each failure.

Last run: 605 statements, 0 failures, 5 skipped (extensions PGlite does not
ship). The rebuilt database contains the same object counts as production:
33 tables, 82 policies, 15 functions, 21 triggers, 99 indexes.

With `--with-migration`, every migration from `20261203150000` onward is applied
to the copy and checked end to end: `cost_egp` unreadable for `anon` and
`authenticated`, granted columns still readable, the view readable by
`authenticated` only, an admin row returning the real cost (150.00), a customer
getting zero rows, `select *` on `products` rejected with `permission denied`,
and the two FCM trigger functions no longer executable by `anon` or
`authenticated` while `service_role` keeps access. All 13 assertions pass.

This proves the snapshot is self-consistent. It does not replace a rebuild on a
real Supabase project, which is the only place with genuine `auth`, `storage`,
`vault` and `pg_net` implementations.

## Rules

- Do not edit these files by hand. Change the database through a migration in
  `supabase/migrations/`, then regenerate the snapshot.
- Do not use this directory as a migration. It is a description of the current
  state, not a change to apply to an existing database.
- Rebuild targets must be Supabase (hosted or local stack), because the schema
  references `auth.users`, `storage.buckets` and `auth.uid()`.
