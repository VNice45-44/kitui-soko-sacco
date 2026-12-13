create table if not exists public.staff_profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  email text not null default '',
  full_name text not null default '',
  role text not null default 'staff' check (role in ('admin', 'staff')),
  status text not null default 'pending' check (status in ('pending', 'active', 'suspended')),
  approved_by uuid references auth.users (id) on delete set null,
  approved_at timestamptz,
  created_at timestamptz not null default now()
);

create or replace function public.is_active_staff()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.staff_profiles
    where user_id = (select auth.uid())
      and status = 'active'
  );
$$;

create or replace function public.is_active_staff_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.staff_profiles
    where user_id = (select auth.uid())
      and role = 'admin'
      and status = 'active'
  );
$$;

create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.staff_profiles (user_id, email, full_name)
  values (
    new.id,
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data ->> 'full_name', '')
  )
  on conflict (user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_staff_profile on auth.users;
create trigger on_auth_user_created_staff_profile
  after insert on auth.users
  for each row execute function public.handle_new_auth_user();

insert into public.staff_profiles (user_id, email, full_name)
select id, coalesce(email, ''), coalesce(raw_user_meta_data ->> 'full_name', '')
from auth.users
on conflict (user_id) do nothing;

create table if not exists public.members (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  member_no text not null unique,
  phone text not null default '',
  shares integer not null default 0 check (shares >= 0),
  savings numeric(14, 2) not null default 0 check (savings >= 0),
  status text not null default 'Active' check (status in ('Active', 'Pending', 'Dormant')),
  created_at timestamptz not null default now()
);

create table if not exists public.employees (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  role text not null default '',
  department text not null default '',
  phone text not null default '',
  status text not null default 'Active' check (status in ('Active', 'On leave', 'Inactive')),
  created_at timestamptz not null default now()
);

create table if not exists public.loans (
  id uuid primary key default gen_random_uuid(),
  borrower text not null,
  member_no text not null default '',
  loan_type text not null default '',
  principal numeric(14, 2) not null default 0 check (principal >= 0),
  balance numeric(14, 2) not null default 0 check (balance >= 0),
  due_date date,
  status text not null default 'Current' check (status in ('Current', 'In arrears', 'Cleared')),
  created_at timestamptz not null default now()
);

create table if not exists public.financial_entries (
  id uuid primary key default gen_random_uuid(),
  entry_type text not null check (entry_type in ('Income', 'Expense', 'Asset', 'Debtor', 'Creditor')),
  description text not null,
  category text not null default '',
  amount numeric(14, 2) not null default 0 check (amount >= 0),
  date date not null default current_date,
  counterparty text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists public.cleaning_logs (
  id uuid primary key default gen_random_uuid(),
  employee text not null,
  area text not null,
  hours numeric(6, 2) not null default 0 check (hours >= 0),
  date date not null default current_date,
  status text not null default 'Complete' check (status in ('Complete', 'Scheduled', 'Missed')),
  created_at timestamptz not null default now()
);

create table if not exists public.contacts (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  organization text not null default '',
  category text not null default 'Other',
  phone text not null default '',
  email text not null default '',
  location text not null default '',
  created_at timestamptz not null default now()
);

alter table public.members enable row level security;
alter table public.staff_profiles enable row level security;
alter table public.employees enable row level security;
alter table public.loans enable row level security;
alter table public.financial_entries enable row level security;
alter table public.cleaning_logs enable row level security;
alter table public.contacts enable row level security;

grant usage on schema public to authenticated;
revoke all on table public.staff_profiles from anon, public;
revoke all on table public.members, public.employees, public.loans, public.financial_entries, public.cleaning_logs, public.contacts from anon, public;
grant select, update on table public.staff_profiles to authenticated;
grant select, insert, update, delete on table public.members, public.employees, public.loans, public.financial_entries, public.cleaning_logs, public.contacts to authenticated;

drop policy if exists "authenticated users read own staff profile" on public.staff_profiles;
create policy "authenticated users read own staff profile"
  on public.staff_profiles for select to authenticated
  using (user_id = (select auth.uid()) or (select public.is_active_staff_admin()));
drop policy if exists "active admins update staff profiles" on public.staff_profiles;
create policy "active admins update staff profiles"
  on public.staff_profiles for update to authenticated
  using ((select public.is_active_staff_admin()))
  with check ((select public.is_active_staff_admin()));
revoke all on function public.is_active_staff() from public, anon;
revoke all on function public.is_active_staff_admin() from public, anon;
grant execute on function public.is_active_staff() to authenticated;
grant execute on function public.is_active_staff_admin() to authenticated;

drop policy if exists "authenticated users manage members" on public.members;
drop policy if exists "active staff manage members" on public.members;
create policy "active staff manage members" on public.members for all to authenticated using ((select public.is_active_staff())) with check ((select public.is_active_staff()));
drop policy if exists "authenticated users manage employees" on public.employees;
drop policy if exists "active staff manage employees" on public.employees;
create policy "active staff manage employees" on public.employees for all to authenticated using ((select public.is_active_staff())) with check ((select public.is_active_staff()));
drop policy if exists "authenticated users manage loans" on public.loans;
drop policy if exists "active staff manage loans" on public.loans;
create policy "active staff manage loans" on public.loans for all to authenticated using ((select public.is_active_staff())) with check ((select public.is_active_staff()));
drop policy if exists "authenticated users manage financial entries" on public.financial_entries;
drop policy if exists "active staff manage financial entries" on public.financial_entries;
create policy "active staff manage financial entries" on public.financial_entries for all to authenticated using ((select public.is_active_staff())) with check ((select public.is_active_staff()));
drop policy if exists "authenticated users manage cleaning logs" on public.cleaning_logs;
drop policy if exists "active staff manage cleaning logs" on public.cleaning_logs;
create policy "active staff manage cleaning logs" on public.cleaning_logs for all to authenticated using ((select public.is_active_staff())) with check ((select public.is_active_staff()));
drop policy if exists "authenticated users manage contacts" on public.contacts;
drop policy if exists "active staff manage contacts" on public.contacts;
create policy "active staff manage contacts" on public.contacts for all to authenticated using ((select public.is_active_staff())) with check ((select public.is_active_staff()));

create index if not exists loans_due_date_idx on public.loans (due_date);
create index if not exists financial_entries_date_idx on public.financial_entries (date desc);
create index if not exists cleaning_logs_date_idx on public.cleaning_logs (date desc);