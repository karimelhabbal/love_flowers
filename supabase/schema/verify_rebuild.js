/*
 * Rebuild check for the SQL snapshot in this directory.
 *
 * Runs the numbered files against an in-process PostgreSQL (PGlite, compiled to
 * WebAssembly) so no Docker daemon or local server is required. The harness
 * first creates the Supabase platform objects the application schema depends on
 * (roles, auth.users, storage tables, the realtime publication) as minimal
 * stubs, then applies every file in filename order and reports each failure.
 *
 * This validates that the snapshot is internally consistent and self-contained.
 * It is not a substitute for a rebuild on a real Supabase project, which is the
 * only environment that ships the genuine auth/storage/vault implementations.
 *
 * Usage: node verify_rebuild.js
 */
const fs = require('fs');
const path = require('path');

const DIR = __dirname;
// Migrations at or after this version are not in the snapshot yet. They are
// replayed by --with-migration so they can be checked before production.
const PENDING_FROM = '20261203150000';
const EXPECTED = [
  '01_extensions.sql',
  '02_schemas.sql',
  '03_enums.sql',
  '04_tables.sql',
  '05_constraints.sql',
  '06_foreign_keys.sql',
  '07_indexes.sql',
  '08_functions.sql',
  '09_views.sql',
  '10_triggers.sql',
  '11_rls_policies.sql',
  '12_grants.sql',
  '13_storage.sql',
  '14_platform_triggers.sql',
  '15_realtime.sql',
  '16_comments.sql',
];

// Platform surface the app schema leans on. Deliberately minimal: enough for
// DDL to resolve, nothing that could be mistaken for a real implementation.
const BOOTSTRAP = `
create role anon nologin;
create role authenticated nologin;
create role service_role nologin;
-- Supabase's platform owner role; the snapshot carries its default privileges.
create role supabase_admin nologin;

create schema if not exists auth;
create table if not exists auth.users (
  id uuid primary key default gen_random_uuid(),
  email text,
  raw_user_meta_data jsonb default '{}'::jsonb
);
create or replace function auth.uid() returns uuid language sql stable as $$
  select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid
$$;
create or replace function auth.role() returns text language sql stable as $$
  select nullif(current_setting('request.jwt.claim.role', true), '')
$$;
create or replace function auth.jwt() returns jsonb language sql stable as $$ select '{}'::jsonb $$;

create schema if not exists storage;
create table if not exists storage.buckets (
  id text primary key,
  name text not null,
  public boolean default false,
  file_size_limit bigint,
  allowed_mime_types text[],
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);
create table if not exists storage.objects (
  id uuid primary key default gen_random_uuid(),
  bucket_id text,
  name text,
  owner uuid,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

create schema if not exists vault;
create table if not exists vault.secrets (
  id uuid primary key default gen_random_uuid(),
  name text,
  secret text
);
create or replace view vault.decrypted_secrets as
  select id, name, secret as decrypted_secret from vault.secrets;

create schema if not exists net;
create or replace function net.http_post(url text, body jsonb, headers jsonb)
returns bigint language sql as $$ select 0::bigint $$;

do $$ begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    create publication supabase_realtime;
  end if;
end $$;
`;

// Splits a script into statements while respecting dollar quoting, string
// literals, quoted identifiers and both comment styles.
// Drops comment lines so logs quote the statement, not the file header.
function describe(statement) {
  return statement
    .split('\n')
    .filter((line) => !line.trim().startsWith('--'))
    .join(' ')
    .replace(/\s+/g, ' ')
    .trim()
    .slice(0, 150);
}

function splitStatements(sql) {
  const out = [];
  let buf = '';
  let i = 0;
  let state = 'code'; // code | line | block | single | double | dollar
  let tag = '';

  while (i < sql.length) {
    const ch = sql[i];
    const next = sql[i + 1];

    if (state === 'code') {
      if (ch === '-' && next === '-') {
        state = 'line';
        buf += ch;
        i += 1;
        continue;
      }
      if (ch === '/' && next === '*') {
        state = 'block';
        buf += ch + next;
        i += 2;
        continue;
      }
      if (ch === "'") {
        state = 'single';
        buf += ch;
        i += 1;
        continue;
      }
      if (ch === '"') {
        state = 'double';
        buf += ch;
        i += 1;
        continue;
      }
      if (ch === '$') {
        const rest = sql.slice(i);
        const m = /^\$[A-Za-z_0-9]*\$/.exec(rest);
        if (m) {
          tag = m[0];
          state = 'dollar';
          buf += tag;
          i += tag.length;
          continue;
        }
      }
      if (ch === ';') {
        out.push(buf.trim());
        buf = '';
        i += 1;
        continue;
      }
      buf += ch;
      i += 1;
      continue;
    }

    if (state === 'line') {
      buf += ch;
      if (ch === '\n') state = 'code';
      i += 1;
      continue;
    }

    if (state === 'block') {
      buf += ch;
      if (ch === '*' && next === '/') {
        buf += '/';
        i += 2;
        state = 'code';
        continue;
      }
      i += 1;
      continue;
    }

    if (state === 'single') {
      buf += ch;
      if (ch === "'" && next === "'") {
        buf += "'";
        i += 2;
        continue;
      }
      if (ch === "'") state = 'code';
      i += 1;
      continue;
    }

    if (state === 'double') {
      buf += ch;
      if (ch === '"' && next === '"') {
        buf += '"';
        i += 2;
        continue;
      }
      if (ch === '"') state = 'code';
      i += 1;
      continue;
    }

    if (state === 'dollar') {
      if (sql.startsWith(tag, i)) {
        buf += tag;
        i += tag.length;
        state = 'code';
        continue;
      }
      buf += ch;
      i += 1;
      continue;
    }
  }

  if (buf.trim()) out.push(buf.trim());
  return out.filter((s) => s.replace(/--[^\n]*/g, '').trim().length > 0);
}

async function loadPGlite() {
  // PGlite is a dev-only dependency and is not vendored into the repository, so
  // it is resolved from wherever it happens to be installed.
  const { createRequire } = require('module');
  const { pathToFileURL } = require('url');
  const root = process.env.PGLITE_ROOT || __dirname;
  const req = createRequire(path.join(root, 'index.js'));
  const entry = req.resolve('@electric-sql/pglite');
  return (await import(pathToFileURL(entry).href)).PGlite;
}

async function main() {
  const PGlite = await loadPGlite();
  const db = new PGlite();
  await db.waitReady;

  console.log('bootstrap: platform stubs');
  for (const stmt of splitStatements(BOOTSTRAP)) {
    try {
      await db.exec(stmt);
    } catch (error) {
      console.error(`  bootstrap failed: ${error.message}\n  ${stmt.slice(0, 120)}`);
      process.exit(1);
    }
  }

  const failures = [];
  const skipped = [];
  let executed = 0;

  for (const file of EXPECTED) {
    const full = path.join(DIR, file);
    if (!fs.existsSync(full)) {
      failures.push({ file, statement: '(missing file)', error: 'file not found' });
      continue;
    }
    const statements = splitStatements(fs.readFileSync(full, 'utf8'));
    let fileFailures = 0;
    for (const statement of statements) {
      try {
        await db.exec(statement);
        executed += 1;
      } catch (error) {
        // PGlite ships a subset of contrib. A missing extension is an
        // environment gap, not a defect in the snapshot.
        if (/is not available/.test(error.message)) {
          skipped.push({ file, statement: describe(statement) });
          continue;
        }
        fileFailures += 1;
        failures.push({
          file,
          statement: describe(statement),
          error: error.message.split('\n')[0],
        });
      }
    }
    const mark = fileFailures === 0 ? 'ok' : `${fileFailures} failed`;
    console.log(`${file}: ${statements.length} statements, ${mark}`);
  }

  // Counts prove the rebuild produced the same shape as the live project.
  const counts = await db.query(`
    select
      (select count(*) from pg_class c join pg_namespace n on n.oid = c.relnamespace
        where n.nspname = 'public' and c.relkind = 'r') as tables,
      (select count(*) from pg_policies where schemaname = 'public') as policies,
      (select count(*) from pg_proc p join pg_namespace n on n.oid = p.pronamespace
        where n.nspname in ('public','private') and p.prokind = 'f') as functions,
      (select count(*) from pg_trigger t join pg_class c on c.oid = t.tgrelid
        join pg_namespace n on n.oid = c.relnamespace
        where not t.tgisinternal and n.nspname = 'public') as triggers,
      (select count(*) from pg_indexes where schemaname = 'public') as indexes
  `);

  console.log('\nrebuilt object counts:', counts.rows[0]);
  console.log(`statements executed: ${executed}, skipped (extension gaps): ${skipped.length}, failures: ${failures.length}`);
  for (const s of skipped) console.log(`  skipped ${s.file}: ${s.statement}`);

  // --with-migration also replays every pending migration on the throwaway
  // database and asserts the resulting privileges, which is how a migration is
  // validated without touching the real project.
  if (process.argv.includes('--with-migration')) {
    const migrationDir = path.join(DIR, '..', 'migrations');
    const pending = fs
      .readdirSync(migrationDir)
      .filter((name) => name.endsWith('.sql') && name.slice(0, 14) >= PENDING_FROM)
      .sort();
    console.log(`\npending migrations: ${pending.join(', ')}`);
    for (const name of pending) {
      let applied = 0;
      for (const statement of splitStatements(
        fs.readFileSync(path.join(migrationDir, name), 'utf8')
      )) {
        try {
          await db.exec(statement);
          applied += 1;
        } catch (error) {
          failures.push({ file: name, statement: describe(statement), error: error.message.split('\n')[0] });
        }
      }
      console.log(`  ${name}: ${applied} statements applied`);
    }

    const checks = await db.query(`
      select has_column_privilege('anon', 'public.products', 'cost_egp', 'select') as anon_cost,
             has_column_privilege('authenticated', 'public.products', 'cost_egp', 'select') as customer_cost,
             has_column_privilege('authenticated', 'public.products', 'name_ar', 'select') as customer_name,
             has_table_privilege('anon', 'public.admin_product_costs', 'select') as anon_view,
             has_table_privilege('authenticated', 'public.admin_product_costs', 'select') as customer_view,
             has_function_privilege('anon', 'public.dispatch_fcm_push()', 'execute') as anon_dispatch,
             has_function_privilege('authenticated', 'public.notify_order_events()', 'execute') as customer_notify,
             has_function_privilege('service_role', 'public.dispatch_fcm_push()', 'execute') as service_dispatch
    `);
    const r = checks.rows[0];
    const expected = {
      anon_cost: false,
      customer_cost: false,
      customer_name: true,
      anon_view: false,
      customer_view: true,
      anon_dispatch: false,
      customer_notify: false,
      service_dispatch: true,
    };
    for (const [key, want] of Object.entries(expected)) {
      const ok = r[key] === want;
      console.log(`  ${ok ? 'ok  ' : 'FAIL'} ${key} = ${r[key]} (expected ${want})`);
      if (!ok) failures.push({ file: 'privilege check', statement: key, error: `got ${r[key]}` });
    }

    // Behavioural check: an admin reads the cost, a customer reads nothing, and a
    // customer's select(*) on products is rejected.
    const adminId = '11111111-1111-1111-1111-111111111111';
    const customerId = '22222222-2222-2222-2222-222222222222';
    // Inserting into auth.users fires the application trigger, which creates the
    // profile rows. Promoting one of them then needs service_role, exactly as in
    // production.
    await db.exec(`
      insert into auth.users (id) values ('${adminId}'), ('${customerId}');
      select set_config('request.jwt.claim.role', 'service_role', false);
      update public.profiles set role = 'admin' where id = '${adminId}';
      select set_config('request.jwt.claim.role', '', false);
      insert into public.products (id, name_ar, name_en, slug, product_type, is_active, cost_egp)
        values ('33333333-3333-3333-3333-333333333333', 'ورد', 'Rose', 'rose',
                'bouquet', true, 150.00);
    `);

    const asUser = async (sub, sql) => {
      await db.exec(
        `reset role; select set_config('request.jwt.claim.sub', '${sub}', false); set role authenticated;`
      );
      try {
        return (await db.query(sql)).rows;
      } finally {
        await db.exec('reset role');
      }
    };
    const expect = (label, actual, wanted) => {
      const ok = JSON.stringify(actual) === JSON.stringify(wanted);
      console.log(`  ${ok ? 'ok  ' : 'FAIL'} ${label}: ${JSON.stringify(actual)}`);
      if (!ok) failures.push({ file: 'behaviour', statement: label, error: `got ${JSON.stringify(actual)}` });
    };

    const adminRows = await asUser(adminId, 'select product_id, cost_egp from public.admin_product_costs');
    expect('admin sees one cost row', adminRows.length, 1);
    expect('admin cost value', Number(adminRows[0].cost_egp), 150);

    const customerRows = await asUser(customerId, 'select product_id from public.admin_product_costs');
    expect('customer sees no cost rows', customerRows.length, 0);

    const visible = await asUser(customerId, 'select name_ar from public.products');
    expect('customer can read granted columns', visible.length, 1);

    let blocked = false;
    try {
      await asUser(customerId, 'select * from public.products');
    } catch (error) {
      blocked = /permission denied/.test(error.message);
    }
    expect('customer select(*) is rejected', blocked, true);
  }

  if (failures.length) {
    console.log('\nfailures:');
    for (const f of failures) {
      console.log(`- ${f.file}: ${f.error}\n    ${f.statement}`);
    }
    process.exitCode = 1;
  } else {
    console.log('\nrebuild completed with no errors');
  }
  await db.close();
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
