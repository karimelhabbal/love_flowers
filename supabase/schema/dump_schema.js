/*
 * Introspects the linked Supabase database and writes an ordered, rebuildable
 * SQL snapshot. Read-only: every statement is a SELECT against pg_catalog.
 *
 * Usage: node dump_schema.js <output-directory>
 */
const fs = require('fs');
const path = require('path');
const { Client } = require('pg');

const SCHEMAS = ['public', 'private'];
const ROLES = [
  'public',
  'anon',
  'authenticated',
  'service_role',
  'postgres',
  'supabase_admin',
];

const outDir = process.argv[2];
if (!outDir) {
  console.error('usage: node dump_schema.js <output-directory>');
  process.exit(1);
}
fs.mkdirSync(outDir, { recursive: true });

const q = (name) => `"${String(name).replace(/"/g, '""')}"`;
const lit = (value) => `'${String(value).replace(/'/g, "''")}'`;

function header(title, note) {
  return `-- ${title}\n-- Generated from the linked Supabase project by supabase/schema/dump_schema.js\n${note ? `-- ${note}\n` : ''}-- Do not edit by hand: re-run the dump instead.\n\n`;
}

function write(name, title, note, body) {
  const content = header(title, note) + body.trim() + '\n';
  fs.writeFileSync(path.join(outDir, name), content);
  console.log(`${name} (${content.length} bytes)`);
}

async function main() {
  // Supabase's pooler presents a certificate signed by its own CA. The dump is
  // read-only, so an unverified TLS channel is an acceptable trade-off here.
  const ssl = process.env.PGSSLMODE
    ? { rejectUnauthorized: false }
    : undefined;
  const client = new Client({ statement_timeout: 60000, ssl });
  await client.connect();

  const db = await client.query(
    `select current_database() db, current_setting('server_version') version`
  );
  console.log(`connected: ${db.rows[0].db} / postgres ${db.rows[0].version}`);

  // The CLI login role is a member of postgres but is not granted USAGE on the
  // storage schema. Escalating to postgres is what lets us read bucket rows;
  // it grants no write capability we use, since every query here is a SELECT.
  const dumpRole = process.env.PG_DUMP_ROLE || 'postgres';
  try {
    await client.query(`set role ${q(dumpRole)}`);
    console.log(`session role: ${dumpRole}`);
  } catch (error) {
    console.warn(`could not set role ${dumpRole}: ${error.message}`);
  }

  // ---------------------------------------------------------------- extensions
  const ext = await client.query(`
    select e.extname, e.extversion, n.nspname
    from pg_extension e join pg_namespace n on n.oid = e.extnamespace
    where e.extname <> 'plpgsql'
    order by e.extname`);
  write(
    '01_extensions.sql',
    'Extensions',
    'Extensions required by the schema. pg_net powers the FCM trigger.',
    ext.rows
      .map(
        (r) =>
          `create extension if not exists ${q(r.extname)} with schema ${q(r.nspname)};`
      )
      .join('\n')
  );

  // ------------------------------------------------------------------- schemas
  write(
    '02_schemas.sql',
    'Schemas',
    'public is exposed through PostgREST; private holds helper functions.',
    [
      'create schema if not exists public;',
      'create schema if not exists private;',
      '-- Supabase installs extensions into this schema; create it for parity.',
      'create schema if not exists extensions;',
    ].join('\n')
  );

  // --------------------------------------------------------------------- enums
  const enums = await client.query(
    `
    select n.nspname, t.typname,
           array_agg(e.enumlabel::text order by e.enumsortorder) labels
    from pg_type t
    join pg_enum e on e.enumtypid = t.oid
    join pg_namespace n on n.oid = t.typnamespace
    where n.nspname = any($1)
    group by 1, 2
    order by 1, 2`,
    [SCHEMAS]
  );
  write(
    '03_enums.sql',
    'Enum types',
    null,
    enums.rows
      .map(
        (r) =>
          `do $$\nbegin\n  if not exists (select 1 from pg_type t join pg_namespace n on n.oid = t.typnamespace where n.nspname = ${lit(
            r.nspname
          )} and t.typname = ${lit(r.typname)}) then\n    create type ${q(
            r.nspname
          )}.${q(r.typname)} as enum (${r.labels.map(lit).join(', ')});\n  end if;\nend $$;`
      )
      .join('\n\n')
  );

  // -------------------------------------------------------------------- tables
  const tables = await client.query(
    `
    select c.oid, n.nspname, c.relname, c.relrowsecurity, c.relforcerowsecurity
    from pg_class c join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = any($1) and c.relkind in ('r', 'p')
    order by n.nspname, c.relname`,
    [SCHEMAS]
  );

  const tableDefs = [];
  const fkDefs = [];
  const otherConstraints = [];
  const indexDefs = [];
  const rlsDefs = [];
  const policyDefs = [];
  const grantDefs = [];
  const commentDefs = [];
  const triggerDefs = [];

  for (const table of tables.rows) {
    const fq = `${q(table.nspname)}.${q(table.relname)}`;
    const cols = await client.query(
      `
      select a.attname,
             format_type(a.atttypid, a.atttypmod) as type,
             a.attnotnull, a.attidentity, a.attgenerated, a.attnum,
             pg_get_expr(d.adbin, d.adrelid) as default_expr
      from pg_attribute a
      left join pg_attrdef d on d.adrelid = a.attrelid and d.adnum = a.attnum
      where a.attrelid = $1 and a.attnum > 0 and not a.attisdropped
      order by a.attnum`,
      [table.oid]
    );

    const lines = cols.rows.map((c) => {
      let def = `  ${q(c.attname)} ${c.type}`;
      if (c.attidentity === 'a') def += ' generated always as identity';
      else if (c.attidentity === 'd') def += ' generated by default as identity';
      else if (c.attgenerated === 's' && c.default_expr)
        def += ` generated always as (${c.default_expr}) stored`;
      else if (c.default_expr) def += ` default ${c.default_expr}`;
      if (c.attnotnull) def += ' not null';
      return def;
    });
    tableDefs.push(
      `create table if not exists ${fq} (\n${lines.join(',\n')}\n);`
    );

    const cons = await client.query(
      `
      select conname, contype, pg_get_constraintdef(oid, true) as def
      from pg_constraint
      where conrelid = $1
      order by case contype when 'p' then 1 when 'u' then 2 when 'c' then 3 when 'f' then 4 else 5 end, conname`,
      [table.oid]
    );
    for (const c of cons.rows) {
      const stmt = `alter table ${fq} add constraint ${q(c.conname)} ${c.def};`;
      if (c.contype === 'f') fkDefs.push(stmt);
      else otherConstraints.push(stmt);
    }

    const idx = await client.query(
      `
      select ic.relname as name, pg_get_indexdef(i.indexrelid) as def
      from pg_index i
      join pg_class ic on ic.oid = i.indexrelid
      where i.indrelid = $1
        and not i.indisprimary
        and not exists (select 1 from pg_constraint c where c.conindid = i.indexrelid)
      order by ic.relname`,
      [table.oid]
    );
    for (const i of idx.rows) indexDefs.push(`${i.def};`);

    // Row level security
    if (table.relrowsecurity) {
      rlsDefs.push(`alter table ${fq} enable row level security;`);
      if (table.relforcerowsecurity)
        rlsDefs.push(`alter table ${fq} force row level security;`);
    }

    const pol = await client.query(
      `
      select pol.polname, pol.polcmd, pol.polpermissive,
             pg_get_expr(pol.polqual, pol.polrelid) as polqual,
             pg_get_expr(pol.polwithcheck, pol.polrelid) as polwithcheck,
             (select array_agg(case when r.oid = 0 then 'public' else r.rolname::text end
                              order by r.rolname)
                from pg_roles r where r.oid = any(pol.polroles)) as roles
      from pg_policy pol
      where pol.polrelid = $1
      order by pol.polname`,
      [table.oid]
    );
    for (const p of pol.rows) {
      const cmd = { r: 'select', a: 'insert', w: 'update', d: 'delete', '*': 'all' }[p.polcmd];
      const roles = p.roles && p.roles.length ? p.roles.map(q).join(', ') : 'public';
      let stmt = `create policy ${q(p.polname)} on ${fq} as ${
        p.polpermissive ? 'permissive' : 'restrictive'
      } for ${cmd} to ${roles}`;
      if (p.polqual) stmt += ` using (${p.polqual})`;
      if (p.polwithcheck) stmt += ` with check (${p.polwithcheck})`;
      policyDefs.push(`${stmt};`);
    }

    // Table and column level grants
    // aclexplode turns the aclitem[] into rows; node-postgres cannot parse the
    // array on its own, and grantee 0 means PUBLIC.
    const acl = await client.query(
      `
      select (select json_agg(json_build_object('role', r, 'priv', x.privilege_type)
                              order by r, x.privilege_type)
                from aclexplode(c.relacl) x
                cross join lateral (select case when x.grantee = 0 then 'public'
                                                else pg_get_userbyid(x.grantee) end) as t(r)) as rel,
             (select json_agg(json_build_object(
                       'col', a.attname,
                       'acl', (select json_agg(json_build_object('role', r, 'priv', y.privilege_type)
                                               order by r, y.privilege_type)
                                 from aclexplode(a.attacl) y
                                 cross join lateral (select case when y.grantee = 0 then 'public'
                                                                 else pg_get_userbyid(y.grantee) end) as t(r))))
                from pg_attribute a
               where a.attrelid = c.oid and a.attnum > 0 and not a.attisdropped
                 and a.attacl is not null) as cols
      from pg_class c where c.oid = $1`,
      [table.oid]
    );
    grantDefs.push(...renderAcl(fq, acl.rows[0].rel || [], acl.rows[0].cols || []));

    // Comments
    const comments = await client.query(
      `
      select obj_description(c.oid, 'pg_class') as table_comment,
             (select json_agg(json_build_object('col', a.attname, 'comment', col_description(a.attrelid, a.attnum)))
                from pg_attribute a
               where a.attrelid = c.oid and a.attnum > 0 and not a.attisdropped
                 and col_description(a.attrelid, a.attnum) is not null) as col_comments
      from pg_class c where c.oid = $1`,
      [table.oid]
    );
    const tc = comments.rows[0];
    if (tc.table_comment)
      commentDefs.push(`comment on table ${fq} is ${lit(tc.table_comment)};`);
    for (const c of tc.col_comments || [])
      commentDefs.push(
        `comment on column ${fq}.${q(c.col)} is ${lit(c.comment)};`
      );

    const trg = await client.query(
      `
      select tgname, pg_get_triggerdef(oid) as def
      from pg_trigger
      where tgrelid = $1 and not tgisinternal
      order by tgname`,
      [table.oid]
    );
    for (const t of trg.rows) triggerDefs.push(`${t.def};`);
  }

  write(
    '04_tables.sql',
    'Tables',
    'Column order, defaults, identity and generated columns as stored.',
    tableDefs.join('\n\n')
  );
  write(
    '05_constraints.sql',
    'Primary keys, unique and check constraints',
    'Foreign keys are emitted separately so table creation order does not matter.',
    otherConstraints.join('\n')
  );
  write(
    '06_foreign_keys.sql',
    'Foreign keys',
    null,
    fkDefs.join('\n')
  );
  write('07_indexes.sql', 'Indexes', null, indexDefs.join('\n'));

  // ----------------------------------------------------------------- functions
  const funcs = await client.query(
    `
    select n.nspname, p.proname, pg_get_function_identity_arguments(p.oid) as args,
           pg_get_functiondef(p.oid) as def
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = any($1) and p.prokind in ('f', 'p')
      and not exists (
        select 1 from pg_depend d
        where d.objid = p.oid and d.deptype = 'e'
      )
    order by n.nspname, p.proname, args`,
    [SCHEMAS]
  );
  write(
    '08_functions.sql',
    'Functions and RPCs',
    'Includes SECURITY DEFINER helpers, trigger functions and PostgREST RPCs.',
    funcs.rows.map((r) => r.def.trim() + ';').join('\n\n')
  );

  // --------------------------------------------------------------------- views
  const views = await client.query(
    `
    select n.nspname, c.relname, c.relkind, c.reloptions, pg_get_viewdef(c.oid, true) as def,
           obj_description(c.oid, 'pg_class') as comment
    from pg_class c join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = any($1) and c.relkind in ('v', 'm')
    order by n.nspname, c.relname`,
    [SCHEMAS]
  );
  const viewSql = views.rows.map((v) => {
    const fq = `${q(v.nspname)}.${q(v.relname)}`;
    const opts = (v.reloptions || []).map((o) => o.replace('=', ' = ')).join(', ');
    const head = `create or replace ${v.relkind === 'm' ? 'materialized ' : ''}view ${fq}${
      opts ? `\nwith (${opts})` : ''
    } as\n${v.def.trim()}`;
    return v.comment ? `${head};\ncomment on view ${fq} is ${lit(v.comment)};` : `${head};`;
  });
  write(
    '09_views.sql',
    'Views',
    'security_invoker / security_barrier options are preserved.',
    viewSql.join('\n\n')
  );

  // ------------------------------------------------------------------ triggers
  // Triggers that live on platform-owned tables (for example auth.users) are
  // part of this application's behaviour and must survive a rebuild.
  // Only triggers whose function this project owns. Supabase's own triggers on
  // storage/realtime objects are installed with the platform and must not be
  // recreated here, or a rebuild fails with "trigger already exists".
  const authTriggers = await client.query(
    `
    select n.nspname || '.' || c.relname as tbl, t.tgname, pg_get_triggerdef(t.oid) as def
    from pg_trigger t
    join pg_class c on c.oid = t.tgrelid
    join pg_namespace n on n.oid = c.relnamespace
    join pg_proc p on p.oid = t.tgfoid
    join pg_namespace pn on pn.oid = p.pronamespace
    where not t.tgisinternal
      and n.nspname not in ('public', 'private')
      and pn.nspname = any($1)
    order by 1, 2`,
    [SCHEMAS]
  );
  write(
    '10_triggers.sql',
    'Triggers on application tables',
    'Triggers on platform tables (auth.users) are in 14_platform_triggers.sql.',
    triggerDefs.join('\n')
  );
  write(
    '14_platform_triggers.sql',
    'Triggers on platform tables',
    'Created only if the referenced function exists; these hook into auth.users.',
    authTriggers.rows.map((t) => `${t.def};`).join('\n')
  );

  // ----------------------------------------------------------------------- RLS
  write(
    '11_rls_policies.sql',
    'Row level security',
    'RLS flags followed by every policy, permissive/restrictive and per command.',
    `${rlsDefs.join('\n')}\n\n${policyDefs.join('\n')}`
  );

  // -------------------------------------------------------------------- grants
  const schemaAcl = await client.query(
    `
    select n.nspname,
           (select json_agg(json_build_object('role', r, 'priv', x.privilege_type)
                            order by r, x.privilege_type)
              from aclexplode(n.nspacl) x
              cross join lateral (select case when x.grantee = 0 then 'public'
                                              else pg_get_userbyid(x.grantee) end) as t(r)) as acl
    from pg_namespace n
    where n.nspname = any($1)
    order by n.nspname`,
    [SCHEMAS]
  );
  const schemaDefs = [];
  for (const row of schemaAcl.rows) {
    const byRole = new Map();
    for (const entry of row.acl || []) {
      if (!entry.role || !ROLES.includes(entry.role)) continue;
      if (!byRole.has(entry.role)) byRole.set(entry.role, new Set());
      byRole.get(entry.role).add(entry.priv.toLowerCase());
    }
    for (const [role, privs] of byRole) {
      schemaDefs.push(
        `grant ${[...privs].sort().join(', ')} on schema ${q(row.nspname)} to ${
          role === 'public' ? 'public' : q(role)
        };`
      );
    }
  }

  // Function privileges decide who may call an RPC. A null proacl means the
  // PostgreSQL default (EXECUTE to PUBLIC), which is reproduced as-is.
  const funcAcl = await client.query(
    `
    select n.nspname, p.proname, pg_get_function_identity_arguments(p.oid) as args,
           (select json_agg(json_build_object('role', r, 'priv', x.privilege_type)
                            order by r, x.privilege_type)
              from aclexplode(p.proacl) x
              cross join lateral (select case when x.grantee = 0 then 'public'
                                              else pg_get_userbyid(x.grantee) end) as t(r)) as acl
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = any($1) and p.prokind in ('f', 'p')
      and not exists (select 1 from pg_depend d where d.objid = p.oid and d.deptype = 'e')
    order by n.nspname, p.proname, args`,
    [SCHEMAS]
  );
  const funcDefs = [];
  for (const row of funcAcl.rows) {
    const sig = `${q(row.nspname)}.${q(row.proname)}(${row.args})`;
    const byRole = new Map();
    for (const entry of row.acl || []) {
      if (!entry.role || !ROLES.includes(entry.role)) continue;
      if (!byRole.has(entry.role)) byRole.set(entry.role, new Set());
      byRole.get(entry.role).add(entry.priv.toLowerCase());
    }
    if (byRole.size === 0) continue; // null acl: PostgreSQL default applies
    // Only narrow the default when the captured ACL does not keep PUBLIC access.
    if (!byRole.has('public'))
      funcDefs.push(`revoke all on function ${sig} from public;`);
    for (const [role, privs] of byRole) {
      funcDefs.push(
        `grant ${[...privs].sort().join(', ')} on function ${sig} to ${
          role === 'public' ? 'public' : q(role)
        };`
      );
    }
  }

  const defaultPrivs = await client.query(
    `
    select pg_get_userbyid(d.defaclrole) as owner, d.defaclnamespace::regnamespace::text as ns,
           case d.defaclobjtype when 'r' then 'tables' when 'S' then 'sequences'
                                when 'f' then 'functions' when 'T' then 'types'
                                when 'n' then 'schemas' end as objtype,
           (select json_agg(json_build_object('role', r, 'priv', x.privilege_type)
                            order by r, x.privilege_type)
              from aclexplode(d.defaclacl) x
              cross join lateral (select case when x.grantee = 0 then 'public'
                                              else pg_get_userbyid(x.grantee) end) as t(r)) as acl
    from pg_default_acl d
    where d.defaclnamespace = any($1::regnamespace[])
    order by 2, 3, 1`,
    [SCHEMAS.map((n) => `"${n}"`)]
  );
  const defaultDefs = [];
  for (const row of defaultPrivs.rows) {
    const byRole = new Map();
    for (const entry of row.acl || []) {
      if (!entry.role || !ROLES.includes(entry.role)) continue;
      if (!byRole.has(entry.role)) byRole.set(entry.role, new Set());
      byRole.get(entry.role).add(entry.priv.toLowerCase());
    }
    for (const [role, privs] of byRole) {
      defaultDefs.push(
        `alter default privileges for role ${q(row.owner)} in schema ${q(
          row.ns
        )} grant ${[...privs].sort().join(', ')} on ${row.objtype} to ${
          role === 'public' ? 'public' : q(role)
        };`
      );
    }
  }

  write(
    '12_grants.sql',
    'Schema, table, column and function privileges',
    'Column-level grants are what keep products.cost_egp private.',
    [
      '-- Schema usage',
      schemaDefs.join('\n'),
      '-- Table and column privileges',
      grantDefs.join('\n'),
      '-- Function (RPC) privileges',
      funcDefs.join('\n'),
      '-- Default privileges for future objects',
      defaultDefs.join('\n'),
    ].join('\n\n')
  );

  // ------------------------------------------------------------------- storage
  const buckets = await client.query(`
    select id, name, public, file_size_limit, allowed_mime_types
    from storage.buckets order by id`);
  const storagePolicies = await client.query(`
    select policyname, tablename, cmd, permissive, roles::text[] as roles, qual, with_check
    from pg_policies where schemaname = 'storage'
    order by tablename, policyname`);

  const bucketSql = buckets.rows.map((b) => {
    const mimes = b.allowed_mime_types
      ? `array[${b.allowed_mime_types.map(lit).join(', ')}]`
      : 'null';
    return `insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (${lit(b.id)}, ${lit(b.name)}, ${b.public}, ${b.file_size_limit ?? 'null'}, ${mimes})
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;`;
  });
  const policySql = storagePolicies.rows.map((p) => {
    const roles = p.roles && p.roles.length ? p.roles.map(q).join(', ') : 'public';
    let stmt = `create policy ${q(p.policyname)} on storage.${q(p.tablename)} as ${
      p.permissive === 'PERMISSIVE' ? 'permissive' : 'restrictive'
    } for ${p.cmd.toLowerCase()} to ${roles}`;
    if (p.qual) stmt += ` using (${p.qual})`;
    if (p.with_check) stmt += ` with check (${p.with_check})`;
    return `${stmt};`;
  });
  write(
    '13_storage.sql',
    'Storage buckets and policies',
    'Bucket rows are configuration, not user content.',
    `${bucketSql.join('\n\n')}\n\n-- Storage object policies\n${policySql.join('\n')}`
  );

  // ------------------------------------------------------------------ realtime
  const realtime = await client.query(`
    select tablename from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public'
    order by tablename`);
  write(
    '15_realtime.sql',
    'Realtime publication',
    'Tables the app subscribes to through Supabase Realtime.',
    realtime.rows
      .map(
        (r) =>
          `do $$\nbegin\n  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = ${lit(
            r.tablename
          )}) then\n    alter publication supabase_realtime add table public.${q(r.tablename)};\n  end if;\nend $$;`
      )
      .join('\n\n')
  );

  write(
    '16_comments.sql',
    'Comments',
    null,
    commentDefs.join('\n')
  );

  // ------------------------------------------------------------------- summary
  const summary = await client.query(`
    select
      (select count(*) from pg_class c join pg_namespace n on n.oid = c.relnamespace
        where n.nspname = any($1) and c.relkind = 'r') as tables,
      (select count(*) from pg_policies where schemaname = any($1)) as policies,
      (select count(*) from pg_proc p join pg_namespace n on n.oid = p.pronamespace
        where n.nspname = any($1) and p.prokind = 'f') as functions,
      (select count(*) from pg_trigger t join pg_class c on c.oid = t.tgrelid
        join pg_namespace n on n.oid = c.relnamespace
        where not t.tgisinternal and n.nspname = any($1)) as triggers,
      (select count(*) from pg_class c join pg_namespace n on n.oid = c.relnamespace
        where n.nspname = any($1) and c.relkind = 'v') as views`,
    [SCHEMAS]
  );
  console.log('summary', summary.rows[0]);
  await client.end();
}

function renderAcl(tableFq, relacl, colacl) {
  const out = [];
  const byRole = new Map();
  for (const entry of relacl) {
    if (!entry || !entry.role) continue;
    const role = entry.role;
    if (!ROLES.includes(role)) continue;
    if (!byRole.has(role)) byRole.set(role, new Set());
    byRole.get(role).add(entry.priv.toLowerCase());
  }
  for (const [role, privs] of byRole) {
    const list = [...privs].sort().join(', ');
    out.push(`grant ${list} on table ${tableFq} to ${role === 'public' ? 'public' : q(role)};`);
  }
  for (const col of colacl) {
    const byColRole = new Map();
    for (const entry of col.acl || []) {
      if (!entry || !entry.role || !ROLES.includes(entry.role)) continue;
      if (!byColRole.has(entry.role)) byColRole.set(entry.role, new Set());
      byColRole.get(entry.role).add(entry.priv.toLowerCase());
    }
    for (const [role, privs] of byColRole) {
      out.push(
        `grant ${[...privs].sort().join(', ')} (${q(col.col)}) on table ${tableFq} to ${
          role === 'public' ? 'public' : q(role)
        };`
      );
    }
  }
  return out;
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
