-- Upgrade the existing synthetic demo schema created by supabase/seed.sql.
-- Run only against a disposable/staging installation whose existing rows are synthetic.
begin;

create table public.signal_workspaces (
  id uuid primary key,
  name text not null
);
create table public.signal_workspace_memberships (
  user_id uuid primary key references auth.users(id) on delete cascade,
  workspace_id uuid not null references public.signal_workspaces(id) on delete cascade
);
create index signal_memberships_workspace_idx
  on public.signal_workspace_memberships (workspace_id);

revoke all on public.signal_workspaces, public.signal_workspace_memberships
  from public, anon, authenticated;
grant select on public.signal_workspace_memberships to authenticated;

alter table public.signal_workspaces enable row level security;
alter table public.signal_workspace_memberships enable row level security;
create policy signal_membership_self
  on public.signal_workspace_memberships for select to authenticated
  using (user_id = (select auth.uid()));

insert into public.signal_workspaces (id, name)
  values ('d0000000-0000-4000-8000-000000000067', 'Synthetic demo');

alter table public.clients
  add column workspace_id uuid not null
  default 'd0000000-0000-4000-8000-000000000067'
  references public.signal_workspaces (id);
alter table public.clients alter column workspace_id drop default;
create index signal_clients_workspace_idx on public.clients (workspace_id);
revoke all on public.clients from public, anon, authenticated;
grant select on public.clients to authenticated;
alter table public.clients enable row level security;
create policy signal_workspace_read on public.clients for select to authenticated
  using (workspace_id = (
    select m.workspace_id
      from public.signal_workspace_memberships m
      where m.user_id = (select auth.uid())
  ));

alter table public.team
  add column workspace_id uuid not null
  default 'd0000000-0000-4000-8000-000000000067'
  references public.signal_workspaces (id);
alter table public.team alter column workspace_id drop default;
create index signal_team_workspace_idx on public.team (workspace_id);
revoke all on public.team from public, anon, authenticated;
grant select on public.team to authenticated;
alter table public.team enable row level security;
create policy signal_workspace_read on public.team for select to authenticated
  using (workspace_id = (
    select m.workspace_id
      from public.signal_workspace_memberships m
      where m.user_id = (select auth.uid())
  ));

alter table public.projects
  add column workspace_id uuid not null
  default 'd0000000-0000-4000-8000-000000000067'
  references public.signal_workspaces (id);
alter table public.projects alter column workspace_id drop default;
create index signal_projects_workspace_idx on public.projects (workspace_id);
revoke all on public.projects from public, anon, authenticated;
grant select on public.projects to authenticated;
alter table public.projects enable row level security;
create policy signal_workspace_read on public.projects for select to authenticated
  using (workspace_id = (
    select m.workspace_id
      from public.signal_workspace_memberships m
      where m.user_id = (select auth.uid())
  ));

alter table public.q3_revenue_commitments
  add column workspace_id uuid not null
  default 'd0000000-0000-4000-8000-000000000067'
  references public.signal_workspaces (id);
alter table public.q3_revenue_commitments alter column workspace_id drop default;
create index signal_q3_revenue_commitments_workspace_idx on public.q3_revenue_commitments (workspace_id);
revoke all on public.q3_revenue_commitments from public, anon, authenticated;
grant select on public.q3_revenue_commitments to authenticated;
alter table public.q3_revenue_commitments enable row level security;
create policy signal_workspace_read on public.q3_revenue_commitments for select to authenticated
  using (workspace_id = (
    select m.workspace_id
      from public.signal_workspace_memberships m
      where m.user_id = (select auth.uid())
  ));

alter table public.clients add constraint signal_clients_workspace_id_unique
  unique (workspace_id, id);
alter table public.projects add constraint signal_projects_workspace_client_fkey
  foreign key (workspace_id, client_id) references public.clients (workspace_id, id);
alter table public.q3_revenue_commitments add constraint signal_commitments_workspace_client_fkey
  foreign key (workspace_id, client_id) references public.clients (workspace_id, id);

commit;
