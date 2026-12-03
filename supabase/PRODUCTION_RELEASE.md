# Production release plan

Status as of 2026-12-03. This document covers the one pending migration and the
order in which the database change and the app build must ship.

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
 20261201190000   |                  | local file, applied remotely as 20261201201910
                  | 20261201201910   |
                  | 20261202123105   |
 20261202130000   |                  | local file, applied remotely as 20261202123105
 20261203150000   |                  | pending, not applied
```

`supabase db push --dry-run --remote` currently refuses to run at all:

```
Remote migration versions not found in local migrations directory.
```

That is the three remote-only versions. Nothing is applied while this is true,
which is safe but blocks the normal workflow. Two ways out:

- Recommended, no file changes: apply migrations one at a time and record them
  with `supabase migration repair` (section 3). `db push` stays unusable.
- Permanent fix, needs approval: rename `20261201190000_device_tokens.sql` to
  `20261201201910_device_tokens.sql`, rename
  `20261202130000_fcm_delivery_pipeline.sql` to `20261202123105_fcm_delivery_pipeline.sql`,
  and reconcile `20261124223558_create_notifications_with_rls` (applied remotely,
  never committed). After that `db push` works again.

Also note the base schema has no migration file at all, so `supabase db reset`
cannot reproduce production from `migrations/` alone. `supabase/schema/` is the
only complete description of it.

## 2. What the pending migration changes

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

Validated on a throwaway copy of the schema (never on production):

```
node supabase/schema/verify_rebuild.js --with-migration
  applying 20261203150000_restrict_product_cost.sql on the rebuilt database
  9 statements applied
  ok   anon_cost = false            ok   admin sees one cost row: 1
  ok   customer_cost = false        ok   admin cost value: 150
  ok   customer_name = true         ok   customer sees no cost rows: 0
  ok   anon_view = false            ok   customer can read granted columns: 1
  ok   customer_view = true         ok   customer select(*) is rejected: true
```

The migration applies cleanly on top of the real schema and produces exactly the
intended access matrix.

## 3. Applying it

Prerequisite: the build that selects explicit columns is live (section 4).

```bash
# 1. Inspect what the CLI would do. Read-only.
npx supabase migration list --remote

# 2. Apply the single file. Either paste it into the SQL editor of the
#    dashboard, or run it through the pooler:
PGHOST=aws-0-eu-west-1.pooler.supabase.com PGPORT=5432 \
PGUSER=... PGPASSWORD=... PGDATABASE=postgres PGSSLMODE=require \
  psql -f supabase/migrations/20261203150000_restrict_product_cost.sql

# 3. Record it in the migration history so future pushes skip it.
npx supabase migration repair --status applied 20261203150000 --remote
```

The file is wrapped in `begin; ... commit;` and is safe to run twice: the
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
notify pgrst, 'reload schema';
```

This restores the previous (leaky) behaviour. It is a data-exposure rollback, so
prefer fixing forward.

## 4. Release ordering

The migration is **backwards incompatible** with every build released so far:
until 2026-12-03 the storefront used `select('*')` on `products`
(`catalog_remote_data_source.dart`, previously lines 41 and 90). After the
migration, those builds get `42501` and the listing, product details and search
screens fail to load for signed-out visitors, customers and admins alike.

Order:

1. Ship the release build that selects explicit columns (1.0.2+3 or later).
2. Confirm adoption. If a forced-update gate is added later, it must be in place
   before step 3; there is none today.
3. Apply the migration and repair the history.
4. Re-run the two verification queries.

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

## 6. Optional follow-ups (need approval)

- Repo hygiene: rename `20261201190000_device_tokens.sql` to
  `20261201201910_device_tokens.sql` and `20261202130000_fcm_delivery_pipeline.sql`
  to `20261202123105_fcm_delivery_pipeline.sql`, then `migration repair` the
  remote-only `20261124223558`. This makes `db push` usable again. Not done:
  it renames tracked files.
- `public.dispatch_fcm_push()` and `public.notify_order_events()` are executable
  by `PUBLIC` (and therefore `anon`). They are trigger functions, so customers
  can call them through PostgREST. Revoking `EXECUTE` from `anon`/`PUBLIC` is a
  one-line hardening step, but it changes grants, so it needs approval.
- `public.products.barcode` is still readable by customers. It is supplier data,
  not catalogue data. Removing it from the public column list is the same shape
  of change as `cost_egp`, and needs approval.
- Duplicate constraints and indexes exist in production (for example
  `branch_flower_inventory_check` next to `branch_flower_reserved_within_quantity`,
  and `cart_items_cart_idx` next to `idx_cart_items_cart`). Harmless but they
  cost writes. Cleanup needs approval.
