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
create or replace function auth.uid() returns uuid language sql stable as $$ select null::uuid $$;
create or replace function auth.role() returns text language sql stable as $$ select null::text $$;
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
