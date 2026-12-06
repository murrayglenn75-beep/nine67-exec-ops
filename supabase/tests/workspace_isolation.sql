
-- Run only against the isolated CI database.
begin;
insert into auth.users (id) values ('a0000000-0000-4000-8000-000000000001'), ('a0000000-0000-4000-8000-000000000002'), ('a0000000-0000-4000-8000-000000000003');
insert into public.signal_workspaces (id, name) values ('d0000000-0000-4000-8000-000000000068', 'Second test workspace');
insert into public.signal_workspace_memberships (user_id, workspace_id) values
  ('a0000000-0000-4000-8000-000000000001','d0000000-0000-4000-8000-000000000067'), ('a0000000-0000-4000-8000-000000000002','d0000000-0000-4000-8000-000000000068');
insert into public.clients (id,name,workspace_id) values (900001,'Other synthetic client','d0000000-0000-4000-8000-000000000068');
insert into public.team (id,name,role,workspace_id) values (900001,'Other synthetic team','lead','d0000000-0000-4000-8000-000000000068');
insert into public.projects (id,client_id,name,updated_at,workspace_id) values (900001,900001,'Other synthetic project',now(),'d0000000-0000-4000-8000-000000000068');
insert into public.q3_revenue_commitments (id,client_id,committed_month,workspace_id) values (900001,900001,'July','d0000000-0000-4000-8000-000000000068');

do $$
begin
  begin
   /**** Verify ingestion cannot accidentally link across workspaces. ****/
    insert into public.projects (id,client_id,name,updated_at,workspace_id)
      values (900002,900001,'Invalid cross-workspace reference',now(),'d0000000-0000-4000-8000-000000000067');
    raise exception 'Cross-workspace project relationship was allowed';
  exception when foreign_key_violation then null;
  end;
end $$;

set local role authenticated;
select set_config('request.jwt.claim.sub', 'a0000000-0000-4000-8000-000000000001', true);
do $$
begin
  if (select count(*) from public.signal_workspace_memberships) <> 1 then
    raise exception 'Member can see other membership or cannot see own';
  end if;
  if not exists (select 1 from public.clients where workspace_id = 'd0000000-0000-4000-8000-000000000067')
     or exists (select 1 from public.clients where workspace_id <> 'd0000000-0000-4000-8000-000000000067') then
    raise exception 'Primary member isolation failed: clients';
  end if;
  if not exists (select 1 from public.team where workspace_id = 'd0000000-0000-4000-8000-000000000067')
     or exists (select 1 from public.team where workspace_id <> 'd0000000-0000-4000-8000-000000000067') then
    raise exception 'Primary member isolation failed: team';
  end if;
  if not exists (select 1 from public.projects where workspace_id = 'd0000000-0000-4000-8000-000000000067')
     or exists (select 1 from public.projects where workspace_id <> 'd0000000-0000-4000-8000-000000000067') then
    raise exception 'Primary member isolation failed: projects';
  end if;
  if not exists (select 1 from public.q3_revenue_commitments where workspace_id = 'd0000000-0000-4000-8000-000000000067')
     or exists (select 1 from public.q3_revenue_commitments where workspace_id <> 'd0000000-0000-4000-8000-000000000067') then
    raise exception 'Primary member isolation failed: q3_revenue_commitments';
  end if;
  begin
    update public.projects set name = 'Unexpected change';
    raise exception 'Authenticated member can write project state';
  exception when insufficient_privilege then null;
  end;
  begin
    insert into public.signal_workspace_memberships (user_id,workspace_id) values ('a0000000-0000-4000-8000-000000000003','d0000000-0000-4000-8000-000000000067');
    raise exception 'Authenticated member can assign access';
  exception when insufficient_privilege then null;
  end;
end $$;

select set_config('request.jwt.claim.sub', 'a0000000-0000-4000-8000-000000000002', true);
do $$
begin
  if (select count(*) from public.clients) <> 1
     or not exists (select 1 from public.clients where workspace_id = 'd0000000-0000-4000-8000-000000000068') then
    raise exception 'Second workspace member isolation failed: clients';
  end if;
  if (select count(*) from public.team) <> 1
     or not exists (select 1 from public.team where workspace_id = 'd0000000-0000-4000-8000-000000000068') then
    raise exception 'Second workspace member isolation failed: team';
  end if;
  if (select count(*) from public.projects) <> 1
     or not exists (select 1 from public.projects where workspace_id = 'd0000000-0000-4000-8000-000000000068') then
    raise exception 'Second workspace member isolation failed: projects';
  end if;
  if (select count(*) from public.q3_revenue_commitments) <> 1
     or not exists (select 1 from public.q3_revenue_commitments where workspace_id = 'd0000000-0000-4000-8000-000000000068') then
    raise exception 'Second workspace member isolation failed: q3_revenue_commitments';
  end if;
end $$;

select set_config('request.jwt.claim.sub', 'a0000000-0000-4000-8000-000000000003', true);
do $$
begin
  if exists (select 1 from public.signal_workspace_memberships) then raise exception 'Unassigned user can see memberships'; end if;
  if exists (select 1 from public.clients) then raise exception 'Unassigned user can see clients'; end if;
  if exists (select 1 from public.team) then raise exception 'Unassigned user can see team'; end if;
  if exists (select 1 from public.projects) then raise exception 'Unassigned user can see projects'; end if;
  if exists (select 1 from public.q3_revenue_commitments) then raise exception 'Unassigned user can see q3_revenue_commitments'; end if;
end $$;

reset role;
set local role anon;
do $$
begin
  if has_table_privilege('public.clients','SELECT') then raise exception 'Anonymous SELECT access to clients'; end if;
  if has_table_privilege('public.team','SELECT') then raise exception 'Anonymous SELECT access to team'; end if;
  if has_table_privilege('public.projects','SELECT') then raise exception 'Anonymous SELECT access to projects'; end if;
  if has_table_privilege('public.q3_revenue_commitments','SELECT') then raise exception 'Anonymous SELECT access to q3_revenue_commitments'; end if;
end $$;
rollback;
