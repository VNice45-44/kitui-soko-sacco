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
alter table public.employees enable row level security;
alter table public.loans enable row level security;
alter table public.financial_entries enable row level security;
alter table public.cleaning_logs enable row level security;
alter table public.contacts enable row level security;

drop policy if exists "authenticated users manage members" on public.members;
create policy "authenticated users manage members" on public.members for all to authenticated using (true) with check (true);
drop policy if exists "authenticated users manage employees" on public.employees;
create policy "authenticated users manage employees" on public.employees for all to authenticated using (true) with check (true);
drop policy if exists "authenticated users manage loans" on public.loans;
create policy "authenticated users manage loans" on public.loans for all to authenticated using (true) with check (true);
drop policy if exists "authenticated users manage financial entries" on public.financial_entries;
create policy "authenticated users manage financial entries" on public.financial_entries for all to authenticated using (true) with check (true);
drop policy if exists "authenticated users manage cleaning logs" on public.cleaning_logs;
create policy "authenticated users manage cleaning logs" on public.cleaning_logs for all to authenticated using (true) with check (true);
drop policy if exists "authenticated users manage contacts" on public.contacts;
create policy "authenticated users manage contacts" on public.contacts for all to authenticated using (true) with check (true);

create index if not exists loans_due_date_idx on public.loans (due_date);
create index if not exists financial_entries_date_idx on public.financial_entries (date desc);
create index if not exists cleaning_logs_date_idx on public.cleaning_logs (date desc);