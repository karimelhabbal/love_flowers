# Production release plan

Status as of 2026-12-05. This document covers the two pending migrations and the
order in which the database changes and the app build must ship.

## 2026-12-05 update — admin/customer parity migration applied

`supabase/migrations/20261206090000_admin_customer_controls.sql` was applied to
the linked project and recorded in `supabase_migrations.schema_migrations`. It:

- seeds 21 `content_blocks` rows for copy that used to live only in
  `AppStrings` (onboarding, About/Privacy/Contact, care/delivery, freshness,
  occasions). Existing rows are never overwritten (`on conflict do nothing`).
- adds `admin_broadcast_notification(...)` and
  `admin_set_primary_product_image(uuid)`, both `SECURITY DEFINER` with an
  explicit `private.is_admin()` check and no execute grant to `anon`.
- re-grants content-block writes to `authenticated`; RLS still restricts them
  to admins.

The client reads these blocks through a shared `StoreCopy` cache with an
`AppStrings` fallback, so older installs keep working offline. The dashboard's
manual-notification tab uses the broadcast RPC and the media library uses the
primary-image RPC. No delivery zone, fee, price or customer data was changed.

## 1. Current migration state

`supabase migration list --linked` shows the local files and the remote history
have drifted apart:

```
 Local            | Remote           | Meaning
 -----------------|------------------|--------------------------------------
                  | 20261124223558   | applied remotely, no local file (base schema)
 20261129150000   | 20261129150000   | in sync
 20261129170000   | 20261129170000   | in sync
 20261129213000   | 20261129213000   | in sync
 20261130140000   | 20261130140000   | in sync
 20261201201910   | 20261201201910   | in sync (renamed locally to match)
 20261202123105   | 20261202123105   | in sync (renamed locally to match)
 20261203150000   |                  | pending, not applied
 20261203160000   |                  | pending, not applied
```

`supabase db push --dry-run --remote` currently refuses to run at all:

```
Remote migration versions not found in local migrations directory.
```

Only `20261124223558` remains. The two drifted filenames have been renamed to
match the remote history (content unchanged, both migrations are idempotent, so
re-running them would be harmless), and the CLI confirms it now reports a single
missing version.

Nothing is applied while this is true, which is safe but blocks `db push`.
Resolving the last version needs approval because both options are production
metadata writes:

- `supabase migration repair --status reverted 20261124223558 --remote` deletes
  the history row. Nothing in the database changes, but history no longer records
  that the notifications objects were created.
- Generate a baseline with `supabase db pull` against a staging project. This is
  the accurate option and also gives `db reset` a chance of working.

Meanwhile, apply migrations one at a time and record them with
`supabase migration repair` (section 3).

Also note the base schema has no migration file at all, so `supabase db reset`
cannot reproduce production from `migrations/` alone. `supabase/schema/` is the
only complete description of it.

## 2. What the pending migrations change

`20261203150000_restrict_product_cost.sql`:

- revokes table-wide `SELECT` on `public.products` from `anon` and `authenticated`;
- grants `SELECT` on the 16 customer-facing columns only, excluding `cost_egp`;
- creates `public.admin_product_costs`, a `security_barrier` view that exposes
  `cost_egp` only to rows where `private.is_admin()` is true;
- reloads the PostgREST schema cache.

Reviewed against the live table (17 columns) and the client code: the granted
list is exactly `productPublicColumns` in
`lib/features/catalog/data/datasources/product_columns.dart`, same order, and
`cost_egp` is the only column withheld.

`20261203160000_restrict_push_rpcs.sql`:

- removes `EXECUTE` on `dispatch_fcm_push()` and `notify_order_events()` from
  `PUBLIC`, `anon` and `authenticated`, keeping it for `service_role`;
- neither function is called by the app or the Edge Function — both are trigger
  functions, and PostgreSQL does not check `EXECUTE` when firing a trigger;
- this is defence in depth rather than a known exploit: a direct call to a
  trigger-returning function is rejected by PostgreSQL anyway.

Both migrations were validated on a throwaway copy of the live schema (never on
production):

```
node supabase/schema/verify_rebuild.js --with-migration
  20261203150000_restrict_product_cost.sql: 9 statements applied
  20261203160000_restrict_push_rpcs.sql:    7 statements applied
  ok  anon_cost = false          ok  admin sees one cost row: 1
  ok  customer_cost = false      ok  admin cost value: 150
  ok  customer_name = true       ok  customer sees no cost rows: 0
  ok  anon_view = false          ok  customer can read granted columns: 1
  ok  customer_view = true       ok  customer select(*) is rejected: true
  ok  anon_dispatch = false      ok  customer_notify = false
  ok  service_dispatch = true
```

They apply cleanly on top of the real schema and produce exactly the intended
access matrix.

## 3. Applying them

Prerequisite: the build that selects explicit columns is live (section 4).
The second migration has no client impact and can be applied independently.

```bash
# 1. Inspect what the CLI would do. Read-only.
npx supabase migration list --remote

# 2. Apply each file in version order. Either paste into the SQL editor of the
#    dashboard, or run through the pooler:
for f in supabase/migrations/20261203150000_restrict_product_cost.sql \
         supabase/migrations/20261203160000_restrict_push_rpcs.sql; do
  PGHOST=aws-0-eu-west-1.pooler.supabase.com PGPORT=5432 \
  PGUSER=... PGPASSWORD=... PGDATABASE=postgres PGSSLMODE=require \
    psql -f "$f"
done

# 3. Record both in the migration history so future pushes skip them.
npx supabase migration repair --status applied \
  20261203150000 20261203160000 --remote
```

Both files are wrapped in `begin; ... commit;` and are safe to run twice: the
`revoke`/`grant` are idempotent and the view uses `create or replace`.

### Verify after applying (read-only)

```sql
-- 1. cost_egp is no longer granted to customers
select has_column_privilege('anon', 'public.products', 'cost_egp', 'select')          as anon_cost,
       has_column_privilege('authenticated', 'public.products', 'cost_egp', 'select') as customer_cost,
       has_column_privilege('authenticated', 'public.products', 'name_ar', 'select')  as customer_name;
-- expected: f | f | t

-- 2. the view exists and is admin-gated
select has_table_privilege('authenticated', 'public.admin_product_costs', 'select') as can_select,
       has_table_privilege('anon', 'public.admin_product_costs', 'select')          as anon_select;
-- expected: t | f

-- 3. trigger functions are no longer callable by customers
select has_function_privilege('anon', 'public.dispatch_fcm_push()', 'execute')          as anon_dispatch,
       has_function_privilege('authenticated', 'public.notify_order_events()', 'execute') as customer_notify,
       has_function_privilege('service_role', 'public.dispatch_fcm_push()', 'execute')    as service_dispatch;
-- expected: f | f | t
```

Then, from a device:

- storefront listing, product details and search still render (they use the
  explicit column list);
- the admin product form still shows and saves the cost;
- `GET /rest/v1/products?select=*` with the publishable key returns
  `42501 permission denied for column cost_egp` — that is the fix working.

### Rollback

```sql
grant select on public.products to anon, authenticated;
drop view if exists public.admin_product_costs;
grant execute on function public.dispatch_fcm_push() to public, anon, authenticated;
grant execute on function public.notify_order_events() to public, anon, authenticated;
notify pgrst, 'reload schema';
```

This restores the previous behaviour. The products part is a data-exposure
rollback, so prefer fixing forward.

## 4. Release ordering

The cost migration is **backwards incompatible** with every build released so
far: until 2026-12-03 the storefront used `select('*')` on `products`
(`catalog_remote_data_source.dart`, previously lines 41 and 90). After the
migration, those builds get `42501` and the listing, product details and search
screens fail to load for signed-out visitors, customers and admins alike.

Order:

1. Ship the release build that selects explicit columns (1.0.2+3 or later).
2. Confirm adoption. If a forced-update gate is added later, it must be in place
   before step 3; there is none today.
3. Apply both migrations and repair the history.
4. Re-run the three verification queries.

`20261203160000_restrict_push_rpcs.sql` is client-independent and can be
applied before or after the app release.

If a build older than 1.0.2 is still in use after step 3, its catalog is broken
with no client-side workaround. Options, in order of preference:

- delay step 3 until the older builds are gone;
- add an in-app minimum-version gate before step 3;
- keep `cost_egp` readable for a fixed window and accept the leak (not advised).

Admin builds older than 1.0.2 also read `select('*')`, so the owner's device
must be updated in the same wave as the customers'.

## 5. Signing

`android/app/build.gradle.kts` still signs `release` with
`signingConfigs.getByName("debug")`, and no upload keystore exists in the
repository. A release APK built today carries the Android debug certificate: it
cannot be published, and it cannot be upgraded to a properly signed build later
without uninstalling (different signing identity).

Before the first store upload:

```bash
keytool -genkeypair -v -keystore upload-keystore.jks -alias upload \
  -keyalg RSA -keysize 2048 -validity 10000
```

Then add `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`,
`keyPassword`), wire a `release` signing config to it, and keep both the keystore
and its passwords outside version control. Play App Signing should be enabled so
Google holds the app signing key; the upload key can then be reset if lost.

## 6. What still needs approval

- **Apply the two pending migrations** to production (section 3). Nothing in this
  repository has been applied to the live database.
- **Resolve `20261124223558`** so `db push` works: either a `migration repair`
  history-row deletion, or a baseline generated with `db pull`. The two renamed
  files are already fixed; this is the last mismatch.
- **Signing identity**: generate and safeguard the upload keystore, then wire it
  into `android/app/build.gradle.kts`.
- `public.products.barcode` is still readable by customers. It is supplier data,
  not catalogue data. Unlike `cost_egp`, the admin form reads and edits it, so
  hiding it needs an admin-only view as well as a client column change — and
  therefore another release ordering constraint.
- Duplicate constraints and indexes exist in production (for example
  `branch_flower_inventory_check` next to `branch_flower_reserved_within_quantity`,
  and `cart_items_cart_idx` next to `idx_cart_items_cart`). Harmless but they
  cost writes. Cleanup needs approval.
- A rebuild on a real Supabase staging project, if a stronger guarantee than the
  PGlite replay is required.
