import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { anonymous, checked, localUrl, syntheticUser } from './local-auth.mjs';

const db = localUrl(process.env.DB_URL, 'postgresql:', '54322');
const primary = 'd0000000-0000-4000-8000-000000000067';
const secondary = 'd0000000-0000-4000-8000-000000000068';
const tables = ['clients', 'team', 'projects', 'q3_revenue_commitments'];

const a = await syntheticUser();
const b = await syntheticUser();
const stranger = await syntheticUser();
for (const id of [a.id, b.id, stranger.id]) assert.match(id, /^[0-9a-f-]{36}$/i);
execFileSync('psql', [db, '-v', 'ON_ERROR_STOP=1'], { input: `
  begin;
  insert into public.signal_workspaces (id, name) values ('${secondary}', 'Synthetic second team');
  insert into public.signal_workspace_memberships (user_id, workspace_id) values
    ('${a.id}', '${primary}'), ('${b.id}', '${secondary}');
  insert into public.clients (id,name,workspace_id) values (900001,'Synthetic second client','${secondary}');
  insert into public.team (id,name,role,workspace_id) values (900001,'Synthetic second staff','lead','${secondary}');
  insert into public.projects (id,client_id,name,updated_at,workspace_id) values
    (900001,900001,'Synthetic second project',now(),'${secondary}');
  insert into public.q3_revenue_commitments (id,client_id,committed_month,workspace_id) values
    (900001,900001,'July','${secondary}');
  commit;
  notify pgrst, 'reload schema';
` });

assert.notEqual(a.id, b.id);
for (const [member, own, other] of [[a, primary, secondary], [b, secondary, primary]]) {
  const memberships = checked(await member.client.from('signal_workspace_memberships')
    .select('user_id,workspace_id'), 'read own membership');
  assert.deepEqual(memberships, [{ user_id: member.id, workspace_id: own }]);
  for (const table of tables) {
    const rows = checked(await member.client.from(table).select('workspace_id'), 'read own ' + table);
    assert.ok(rows.length > 0 && rows.every(row => row.workspace_id === own), 'No cross-tenant rows: ' + table);
    const cross = checked(await member.client.from(table).select('workspace_id').eq('workspace_id', other), 'filter foreign ' + table);
    assert.deepEqual(cross, []);
  }
  const rejected = await member.client.from('projects').update({ name: 'Must not write' }).eq('workspace_id', own);
  assert.equal(rejected.error?.code, '42501');
}
for (const table of tables) {
  assert.deepEqual(checked(await stranger.client.from(table).select('workspace_id'), 'read unassigned ' + table), []);
  const unauthed = await anonymous().from(table).select('workspace_id');
  // New deployments with explicit API exposure may hide ungranted tables entirely.
  assert.ok(['42501', 'PGRST205'].includes(unauthed.error?.code), 'Anonymous cannot read ' + table);
}
console.log('Local Auth/PostgREST: two separate password sessions can read only their own workspace; both cross-reads, member writes, unassigned reads and anonymous access denied.');
