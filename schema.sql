-- Execute em um projeto Supabase novo. Não use dados reais antes da revisão institucional.
create table public.profiles(id uuid primary key references auth.users on delete cascade, data jsonb not null default '{}');
create table public.moderators(id uuid primary key references auth.users on delete cascade);
create table public.contributions(id uuid primary key default gen_random_uuid(), owner uuid not null default auth.uid() references auth.users on delete cascade, category text not null, municipality text not null, title text not null, description text not null, status text not null default 'Pendente' check(status in ('Pendente','Aprovada','Revisão solicitada','Recusada')), reason text not null default '', created_at timestamptz not null default now());
alter table public.profiles enable row level security;
alter table public.moderators enable row level security;
alter table public.contributions enable row level security;
create policy own_profile on public.profiles for all to authenticated using(id=auth.uid()) with check(id=auth.uid());
create policy own_role on public.moderators for select to authenticated using(id=auth.uid());
create policy read_contributions on public.contributions for select to authenticated using(owner=auth.uid() or exists(select 1 from public.moderators where id=auth.uid()));
create policy submit_contribution on public.contributions for insert to authenticated with check(owner=auth.uid() and status='Pendente' and reason='');
create policy moderate on public.contributions for update to authenticated using(exists(select 1 from public.moderators where id=auth.uid())) with check(exists(select 1 from public.moderators where id=auth.uid()));
revoke all on public.contributions from anon, authenticated;
grant select, insert(category,municipality,title,description), update(status,reason) on public.contributions to authenticated;
-- Publicação: apenas campos públicos, sem identificadores pessoais.
create view public.published as select category,municipality,title,description,created_at from public.contributions where status='Aprovada';
revoke all on public.published from public;
grant select on public.published to anon,authenticated;
-- Para habilitar moderador, pelo SQL Editor: insert into public.moderators values ('UUID_DO_USUARIO');
-- Exigir perfil prévio também no servidor.
drop policy submit_contribution on public.contributions;
create policy submit_contribution on public.contributions for insert to authenticated with check(owner=auth.uid() and status='Pendente' and reason='' and exists(select 1 from public.profiles where id=auth.uid()));
