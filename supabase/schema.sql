create table if not exists public.staff_profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  employee_id uuid,
  email text not null default '',
  full_name text not null default '',
  role text not null default 'staff',
  status text not null default 'pending' check (status in ('pending', 'active', 'suspended')),
  approved_by uuid references auth.users (id) on delete set null,
  approved_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.attendance_review_settings (
  id integer primary key check (id = 1),
  missed_shift_threshold integer not null default 4 check (missed_shift_threshold between 1 and 30),
  rolling_days integer not null default 30 check (rolling_days between 1 and 365),
  updated_by uuid references auth.users(id) on delete set null,
  updated_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);
create table if not exists public.internal_threads (
  id uuid primary key default gen_random_uuid(),
  subject text not null check (length(trim(subject)) between 1 and 180),
  first_message text not null check (length(trim(first_message)) between 1 and 4000),
  target_role text not null check (target_role in (
    'owner', 'admin', 'general_manager', 'finance_officer', 'credit_officer',
    'asset_manager', 'hr_officer', 'board_member', 'staff'
  )),
  created_by uuid not null references auth.users (id) on delete restrict,
  created_by_name text not null default '',
  created_by_role text not null,
  status text not null default 'open' check (status in ('open', 'in_progress', 'resolved')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table if not exists public.internal_thread_replies (
  id uuid primary key default gen_random_uuid(),
  thread_id uuid not null references public.internal_threads (id) on delete restrict,
  sender_id uuid not null references auth.users (id) on delete restrict,
  sender_name text not null default '',
  message text not null check (length(trim(message)) between 1 and 4000),
  created_at timestamptz not null default now()
);
insert into public.attendance_review_settings (id, missed_shift_threshold, rolling_days)
values (1, 4, 30)
on conflict (id) do nothing;
alter table public.staff_profiles add column if not exists employee_id uuid;

alter table public.staff_profiles drop constraint if exists staff_profiles_role_check;
alter table public.staff_profiles
  add constraint staff_profiles_role_check check (role in (
    'owner', 'admin', 'general_manager', 'finance_officer', 'credit_officer',
    'asset_manager', 'hr_officer', 'board_member', 'staff'
  ));

create or replace function public.has_workspace_permission(p_area text, p_action text default 'read')
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.staff_profiles profile
    where profile.user_id = (select auth.uid())
      and profile.status = 'active'
      and (
        profile.role in ('owner', 'admin')
        or (
          p_action = 'read'
          and (
            profile.role = 'board_member'
            or profile.role = 'general_manager'
            or (profile.role = 'finance_officer' and p_area in ('loans', 'loan_applications', 'loan_products', 'guarantees', 'loan_installments', 'loan_repayments', 'loan_repayment_reversals', 'members', 'savings_transactions', 'managed_units', 'assets', 'unit_cashflows', 'financial_entries', 'cash_accounts', 'cash_movements', 'staff_expenses'))
            or (profile.role = 'credit_officer' and p_area in ('members', 'savings_transactions', 'loans', 'loan_products', 'loan_applications', 'guarantees', 'loan_installments', 'loan_repayments'))
            or (profile.role = 'asset_manager' and p_area in ('managed_units', 'assets', 'unit_cashflows', 'financial_entries'))
            or (profile.role = 'hr_officer' and p_area in ('employees', 'attendance', 'attendance_review_settings', 'attendance_corrections', 'staff_expenses', 'cleaning_logs'))
          )
        )
        or (
          p_action = 'write'
          and (
            (profile.role = 'general_manager' and p_area <> 'loans')
            or (profile.role = 'finance_officer' and p_area in ('financial_entries', 'cash_accounts', 'cash_movements', 'loan_applications', 'loan_repayments', 'loan_repayment_reversals', 'savings_transactions', 'staff_expenses'))
            or (profile.role = 'credit_officer' and p_area in ('loan_products', 'loan_applications', 'guarantees', 'loan_repayments'))
            or (profile.role = 'asset_manager' and p_area in ('managed_units', 'assets', 'unit_cashflows'))
            or (profile.role = 'hr_officer' and p_area in ('employees', 'attendance', 'attendance_review_settings', 'staff_expenses', 'cleaning_logs'))
          )
        )
      )
  );
$$;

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
      and role in ('owner', 'admin')
      and status = 'active'
  );
$$;

create or replace function public.is_active_staff_hr()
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
      and role = 'hr_officer'
      and status = 'active'
  );
$$;

create or replace function public.stamp_internal_thread()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  profile public.staff_profiles%rowtype;
begin
  select * into profile from public.staff_profiles where user_id = (select auth.uid()) and status = 'active';
  if not found then raise exception 'Active staff access is required.'; end if;
  if tg_op = 'INSERT' then
    new.created_by := profile.user_id;
    new.created_by_name := profile.full_name;
    new.created_by_role := profile.role;
    new.status := 'open';
    new.created_at := now();
    new.updated_at := new.created_at;
  else
    if new.subject is distinct from old.subject
      or new.first_message is distinct from old.first_message
      or new.target_role is distinct from old.target_role
      or new.created_by is distinct from old.created_by
      or new.created_by_name is distinct from old.created_by_name
      or new.created_by_role is distinct from old.created_by_role
      or new.created_at is distinct from old.created_at then
      raise exception 'Request details cannot be edited after submission.';
    end if;
    if new.status is distinct from old.status and profile.role not in ('owner', 'admin') and profile.role <> old.target_role then
      raise exception 'Only the assigned team or an administrator can update request status.';
    end if;
    new.updated_at := now();
  end if;
  return new;
end;
$$;

create or replace function public.stamp_internal_reply()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  select full_name into new.sender_name
  from public.staff_profiles
  where user_id = (select auth.uid()) and status = 'active';
  if not found then raise exception 'Active staff access is required.'; end if;
  new.sender_id := (select auth.uid());
  new.created_at := now();
  update public.internal_threads set updated_at = now() where id = new.thread_id;
  return new;
end;
$$;

create or replace function public.prevent_hr_profile_escalation()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select public.is_active_staff_hr()) then
    if not (select public.is_active_staff_admin()) then
    if new.user_id is distinct from old.user_id
      or new.email is distinct from old.email
      or new.full_name is distinct from old.full_name
      or new.role is distinct from old.role
      or new.status is distinct from old.status
      or new.approved_by is distinct from old.approved_by
      or new.approved_at is distinct from old.approved_at
      or new.created_at is distinct from old.created_at then
      raise exception 'HR may only link an existing employee profile.';
    end if;
    if new.employee_id is not null and not exists (
      select 1 from public.employees employee
      where employee.id = new.employee_id and employee.status = 'Active'
    ) then
      raise exception 'HR may only link an active employee record.';
    end if;
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists internal_threads_stamp on public.internal_threads;
create trigger internal_threads_stamp before insert or update on public.internal_threads
  for each row execute function public.stamp_internal_thread();
drop trigger if exists internal_thread_replies_stamp on public.internal_thread_replies;
create trigger internal_thread_replies_stamp before insert on public.internal_thread_replies
  for each row execute function public.stamp_internal_reply();
drop trigger if exists staff_profiles_prevent_hr_escalation on public.staff_profiles;
create trigger staff_profiles_prevent_hr_escalation before update on public.staff_profiles
  for each row execute function public.prevent_hr_profile_escalation();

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

create or replace function public.protect_last_active_owner()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_owner_count integer;
begin
  if old.role = 'owner' and old.status = 'active'
    and (new.role <> 'owner' or new.status <> 'active') then
    perform pg_advisory_xact_lock(733191, 1);
    select count(*) into v_owner_count
    from public.staff_profiles
    where role = 'owner' and status = 'active' and user_id <> old.user_id;
    if v_owner_count = 0 then
      raise exception 'The last active Owner cannot be demoted or suspended';
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists staff_last_owner_protect on public.staff_profiles;
create trigger staff_last_owner_protect before update of role, status on public.staff_profiles
for each row execute function public.protect_last_active_owner();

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

create table if not exists public.savings_transactions (
  id uuid primary key default gen_random_uuid(),
  member_no text not null references public.members(member_no) on update cascade,
  transaction_type text not null check (transaction_type in ('Deposit', 'Withdrawal', 'Adjustment', 'Opening balance', 'Loan overpayment')),
  direction text not null check (direction in ('In', 'Out')),
  amount numeric(14, 2) not null check (amount > 0),
  date date not null default current_date,
  reference text not null unique check (length(trim(reference)) > 0),
  description text not null default '',
  created_by uuid references auth.users(id) on delete set null,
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

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'staff_profiles_employee_id_fkey'
      and conrelid = 'public.staff_profiles'::regclass
  ) then
    alter table public.staff_profiles
      add constraint staff_profiles_employee_id_fkey
      foreign key (employee_id) references public.employees(id) on delete set null;
  end if;
end;
$$;
update public.staff_profiles profile
set employee_id = employee.id
from public.employees employee
where profile.employee_id is null
  and lower(trim(profile.full_name)) = lower(trim(employee.name))
  and (
    select count(*) from public.employees same_name
    where lower(trim(same_name.name)) = lower(trim(employee.name))
  ) = 1;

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

alter table public.loans enable row level security;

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

create table if not exists public.managed_units (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  unit_type text not null default '',
  location text not null default '',
  status text not null default 'Active' check (status in ('Active', 'Inactive')),
  notes text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists public.assets (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  asset_type text not null default '',
  managed_unit text not null default '',
  location text not null default '',
  purchase_cost numeric(14, 2) not null default 0 check (purchase_cost >= 0),
  current_value numeric(14, 2) not null default 0 check (current_value >= 0),
  status text not null default 'Active' check (status in ('Active', 'Under valuation', 'Disposed')),
  created_at timestamptz not null default now()
);

create table if not exists public.unit_cashflows (
  id uuid primary key default gen_random_uuid(),
  managed_unit text not null,
  flow_type text not null check (flow_type in ('Income', 'Expense')),
  category text not null default '',
  description text not null,
  amount numeric(14, 2) not null check (amount > 0),
  account_name text not null,
  date date not null default current_date,
  reference text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists public.loan_products (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  guarantor_coverage_ratio numeric(8, 4) not null check (guarantor_coverage_ratio > 0),
  max_amount numeric(14, 2) not null check (max_amount > 0),
  interest_rate numeric(8, 4) not null check (interest_rate >= 0),
  interest_method text not null check (interest_method in ('flat', 'reducing_balance', 'none')),
  repayment_frequency text not null check (repayment_frequency in ('monthly', 'fortnightly', 'weekly')),
  allow_advance_payments boolean not null default false,
  term_months integer not null check (term_months > 0),
  late_fees_enabled boolean not null default false,
  status text not null default 'Active' check (status in ('Active', 'Inactive')),
  created_at timestamptz not null default now(),
  check (interest_method <> 'none' or interest_rate = 0)
);
alter table public.loan_products add column if not exists allow_advance_payments boolean not null default false;

create table if not exists public.cash_accounts (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  account_type text not null default 'Bank',
  opening_balance numeric(14, 2) not null default 0 check (opening_balance >= 0),
  status text not null default 'Active' check (status in ('Active', 'Inactive')),
  created_at timestamptz not null default now()
);

create table if not exists public.cash_movements (
  id uuid primary key default gen_random_uuid(),
  account_name text not null references public.cash_accounts(name),
  direction text not null check (direction in ('In', 'Out')),
  category text not null default '',
  description text not null default '',
  amount numeric(14, 2) not null check (amount > 0),
  date date not null default current_date,
  reference text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists public.loan_applications (
  id uuid primary key default gen_random_uuid(),
  loan_reference text not null unique,
  borrower text not null,
  member_no text not null references public.members(member_no),
  product_name text not null references public.loan_products(name),
  principal numeric(14, 2) not null check (principal > 0),
  term_months integer not null check (term_months > 0),
  first_due_date date not null,
  status text not null default 'Draft' check (status in ('Draft', 'Submitted', 'Under review', 'Approved', 'Disbursed', 'Current', 'In arrears', 'Cleared', 'Rejected')),
  cash_account text not null default '',
  disbursed_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.guarantees (
  id uuid primary key default gen_random_uuid(),
  loan_reference text not null references public.loan_applications(loan_reference),
  borrower_member_no text not null references public.members(member_no),
  guarantor text not null,
  member_no text not null references public.members(member_no),
  amount numeric(14, 2) not null check (amount > 0),
  status text not null default 'Pending' check (status in ('Pending', 'Accepted', 'Released', 'Called', 'Rejected')),
  created_at timestamptz not null default now()
);

create table if not exists public.loan_repayments (
  id uuid primary key default gen_random_uuid(),
  loan_reference text not null references public.loan_applications(loan_reference),
  borrower text not null,
  amount numeric(14, 2) not null check (amount > 0),
  principal_paid numeric(14, 2) not null default 0 check (principal_paid >= 0),
  interest_paid numeric(14, 2) not null default 0 check (interest_paid >= 0),
  overpayment_to_savings numeric(14, 2) not null default 0 check (overpayment_to_savings >= 0),
  date date not null default current_date,
  reference text not null,
  created_at timestamptz not null default now(),
  check (amount = principal_paid + interest_paid + overpayment_to_savings)
);
alter table public.loan_repayments add column if not exists overpayment_to_savings numeric(14, 2) not null default 0 check (overpayment_to_savings >= 0);
do $$
declare
  v_constraint record;
begin
  for v_constraint in
    select conname
    from pg_constraint
    where conrelid = 'public.loan_repayments'::regclass
      and contype = 'c'
      and pg_get_constraintdef(oid) like '%principal_paid%'
      and pg_get_constraintdef(oid) like '%interest_paid%'
      and pg_get_constraintdef(oid) like '%amount%'
  loop
    execute format('alter table public.loan_repayments drop constraint %I', v_constraint.conname);
  end loop;
end;
$$;
alter table public.loan_repayments drop constraint if exists loan_repayments_total_allocation_check;
alter table public.loan_repayments
  add constraint loan_repayments_total_allocation_check
  check (amount = principal_paid + interest_paid + overpayment_to_savings);
create unique index if not exists loan_repayments_reference_unique
  on public.loan_repayments (reference) where length(trim(reference)) > 0;

create table if not exists public.loan_installments (
  id uuid primary key default gen_random_uuid(),
  loan_reference text not null references public.loan_applications(loan_reference),
  installment_no integer not null check (installment_no > 0),
  due_date date not null,
  principal_due numeric(14, 2) not null check (principal_due >= 0),
  interest_due numeric(14, 2) not null check (interest_due >= 0),
  principal_paid numeric(14, 2) not null default 0 check (principal_paid >= 0),
  interest_paid numeric(14, 2) not null default 0 check (interest_paid >= 0),
  status text not null default 'Due' check (status in ('Due', 'Partial', 'Paid')),
  created_at timestamptz not null default now(),
  unique (loan_reference, installment_no),
  check (principal_paid <= principal_due),
  check (interest_paid <= interest_due)
);

create table if not exists public.loan_repayment_reversals (
  id uuid primary key default gen_random_uuid(),
  repayment_id uuid not null references public.loan_repayments(id) on delete restrict,
  loan_reference text not null references public.loan_applications(loan_reference) on delete restrict,
  reason text not null check (length(trim(reason)) > 0),
  status text not null default 'Pending' check (status in ('Pending', 'Approved', 'Rejected')),
  requested_by uuid not null default auth.uid() references auth.users(id) on delete restrict,
  approved_by uuid references auth.users(id) on delete restrict,
  created_at timestamptz not null default now(),
  approved_at timestamptz
);
alter table public.loan_repayment_reversals drop constraint if exists loan_repayment_reversals_repayment_id_key;
create unique index if not exists loan_repayment_reversals_active_unique
  on public.loan_repayment_reversals (repayment_id)
  where status in ('Pending', 'Approved');

create table if not exists public.attendance (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete set null default auth.uid(),
  employee_id uuid references public.employees(id) on delete set null,
  employee text not null,
  work_date date not null default current_date,
  clock_in time,
  clock_out time,
  hours numeric(6, 2) not null default 0 check (hours >= 0),
  status text not null default 'Present' check (status in ('Present', 'Late', 'Absent', 'Leave')),
  correction_reason text not null default '',
  corrected_by uuid references auth.users(id) on delete set null,
  corrected_at timestamptz,
  created_at timestamptz not null default now()
);
alter table public.attendance add column if not exists employee_id uuid references public.employees(id) on delete set null;
alter table public.attendance add column if not exists correction_reason text not null default '';
alter table public.attendance add column if not exists corrected_by uuid references auth.users(id) on delete set null;
alter table public.attendance add column if not exists corrected_at timestamptz;
update public.attendance attendance_row
set employee_id = employee.id
from public.employees employee
where attendance_row.employee_id is null
  and lower(trim(attendance_row.employee)) = lower(trim(employee.name))
  and (
    select count(*) from public.employees same_name
    where lower(trim(same_name.name)) = lower(trim(employee.name))
  ) = 1;

create table if not exists public.attendance_corrections (
  id uuid primary key default gen_random_uuid(),
  attendance_id uuid not null references public.attendance(id) on delete restrict,
  corrected_by uuid not null references auth.users(id) on delete restrict,
  reason text not null check (length(trim(reason)) > 0),
  before_state jsonb not null,
  after_state jsonb not null,
  created_at timestamptz not null default now()
);

create table if not exists public.staff_expenses (
  id uuid primary key default gen_random_uuid(),
  employee text not null,
  category text not null,
  description text not null,
  amount numeric(14, 2) not null check (amount > 0),
  date date not null default current_date,
  receipt_ref text not null default '',
  created_at timestamptz not null default now()
);

insert into public.managed_units (name, unit_type, location, notes)
values (
  'FoFo',
  'Existing operating business',
  'Mombasa, Coast',
  'Existing 3D-printing operation managed as a SACCO asset and operating unit; this record does not form a new company.'
)
on conflict (name) do nothing;

insert into public.assets (name, asset_type, managed_unit, location, purchase_cost, current_value, status)
select 'FoFo 3D printing operation', 'Operating unit', 'FoFo', 'Mombasa, Coast', 0, 1500000, 'Under valuation'
where not exists (
  select 1 from public.assets where name = 'FoFo 3D printing operation' and managed_unit = 'FoFo'
);
update public.assets
set current_value = 1500000
where name = 'FoFo 3D printing operation'
  and managed_unit = 'FoFo'
  and current_value = 0
  and status = 'Under valuation';

create or replace function public.validate_cash_movement()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_opening numeric(14, 2);
  v_balance numeric(14, 2);
begin
  select opening_balance into v_opening
  from public.cash_accounts
  where name = new.account_name and status = 'Active'
  for update;
  if not found then
    raise exception 'Cash account is missing or inactive';
  end if;

  select v_opening + coalesce(sum(case when direction = 'In' then amount else -amount end), 0)
  into v_balance
  from public.cash_movements
  where account_name = new.account_name;

  if new.direction = 'Out' and new.amount > v_balance then
    raise exception 'Insufficient cash in account: available %, requested %', v_balance, new.amount;
  end if;
  return new;
end;
$$;

create or replace function public.protect_cash_account_balance()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_balance numeric(14, 2);
begin
  select coalesce(sum(case when direction = 'In' then amount else -amount end), 0)
  into v_balance
  from public.cash_movements
  where account_name = old.name;
  if exists (select 1 from public.cash_movements where account_name = old.name)
    and (new.name <> old.name or new.opening_balance <> old.opening_balance) then
    raise exception 'Cash account name and opening balance cannot be changed after movements are posted';
  end if;
  if new.status = 'Inactive' and v_balance + old.opening_balance <> 0 then
    raise exception 'Cash account cannot be deactivated while it has a non-zero balance';
  end if;
  return new;
end;
$$;

create or replace function public.prevent_cash_movement_mutation()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  raise exception 'Posted financial records are append-only; post a correcting entry instead';
end;
$$;

create or replace function public.post_unit_cashflow()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.cash_movements (
    account_name, direction, category, description, amount, date, reference
  ) values (
    new.account_name,
    case when new.flow_type = 'Income' then 'In' else 'Out' end,
    'FoFo · ' || new.category,
    new.description,
    new.amount,
    new.date,
    case when new.reference = '' then 'FoFo:' || new.id::text else 'FoFo:' || new.reference end
  );
  return new;
end;
$$;

create or replace function public.guard_installment_mutation()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if coalesce(current_setting('app.loan_system_write', true), '') <> 'true' then
    raise exception 'Repayment schedules are system-managed';
  end if;
  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;

create or replace function public.validate_guarantee_commitment()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_savings numeric(14, 2);
  v_status text;
  v_guarantor_name text;
  v_borrower_no text;
  v_committed numeric(14, 2);
  v_loan_committed numeric(14, 2);
  v_required numeric(14, 2);
  v_loan_principal numeric(14, 2);
  v_coverage_ratio numeric(8, 4);
  v_loan_status text;
begin
  if tg_op = 'UPDATE' then
    if old.status in ('Accepted', 'Called') and new.status not in ('Accepted', 'Called', 'Released') then
      raise exception 'An accepted guarantee cannot be withdrawn before the loan is cleared';
    end if;
    if new.status = 'Released' then
      select status into v_loan_status
      from public.loan_applications
      where loan_reference = new.loan_reference;
      if v_loan_status <> 'Cleared' then
        raise exception 'Guarantee can only be released after the loan is cleared';
      end if;
    end if;
    if new.status = 'Called' then
      if not exists (
        select 1 from public.loan_installments
        where loan_reference = new.loan_reference
          and due_date < current_date
          and (principal_paid < principal_due or interest_paid < interest_due)
      ) then
        raise exception 'Guarantee can only be called for a loan in arrears';
      end if;
    end if;
  end if;

  if tg_op = 'DELETE' then
    if old.status in ('Accepted', 'Called') then
      select status into v_loan_status
      from public.loan_applications
      where loan_reference = old.loan_reference;
      if v_loan_status <> 'Cleared' then
        raise exception 'Accepted guarantee cannot be deleted before the loan is cleared';
      end if;
    end if;
    return old;
  end if;

  select name, savings, status into v_guarantor_name, v_savings, v_status
  from public.members
  where member_no = new.member_no
  for update;
  if not found or v_status <> 'Active' then
    raise exception 'Guarantor must be an active SACCO member';
  end if;
  if lower(trim(new.guarantor)) <> lower(trim(v_guarantor_name)) then
    raise exception 'Guarantor name must match the member register';
  end if;

  select member_no into v_borrower_no
  from public.loan_applications
  where loan_reference = new.loan_reference;
  if not found then
    raise exception 'Loan application reference does not exist';
  end if;
  if new.member_no = v_borrower_no or new.borrower_member_no <> v_borrower_no then
    raise exception 'Borrower cannot guarantee their own loan and borrower member number must match the application';
  end if;
  if new.status not in ('Accepted', 'Called') then
    return new;
  end if;

  select coalesce(sum(amount), 0) into v_committed
  from public.guarantees
  where member_no = new.member_no
    and status in ('Accepted', 'Called')
    and (tg_op = 'INSERT' or id <> new.id);
  if v_committed + new.amount > v_savings then
    raise exception 'Guarantee exceeds guarantor uncommitted savings: available %, requested %', greatest(v_savings - v_committed, 0), new.amount;
  end if;
  select principal, status into v_loan_principal, v_loan_status
  from public.loan_applications
  where loan_reference = new.loan_reference;
  if v_loan_status in ('Approved', 'Disbursed', 'Current', 'In arrears') then
    select guarantor_coverage_ratio into v_coverage_ratio
    from public.loan_products where name = (
      select product_name from public.loan_applications where loan_reference = new.loan_reference
    );
    select coalesce(sum(amount), 0) into v_loan_committed
    from public.guarantees
    where loan_reference = new.loan_reference
      and status in ('Accepted', 'Called')
      and id <> new.id;
    v_required := v_loan_principal * v_coverage_ratio;
    if v_loan_committed + new.amount < v_required then
      raise exception 'Accepted guarantee coverage cannot be reduced below product requirement';
    end if;
  end if;
  return new;
end;
$$;

create or replace function public.protect_guarantor_savings()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_committed numeric(14, 2);
begin
  if new.savings is distinct from old.savings
    and coalesce(current_setting('app.savings_system_write', true), '') <> 'true' then
    raise exception 'Member savings are ledger-derived; post a savings transaction instead';
  end if;
  select coalesce(sum(amount), 0) into v_committed
  from public.guarantees
  where member_no = old.member_no and status in ('Accepted', 'Called');
  if new.savings < v_committed then
    raise exception 'Member savings cannot be reduced below accepted guarantee commitments';
  end if;
  if new.status <> 'Active' and v_committed > 0 then
    raise exception 'Member cannot become inactive while guaranteeing an unsettled loan';
  end if;
  return new;
end;
$$;

create or replace function public.protect_member_savings_insert()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.savings <> 0 then
    raise exception 'New member savings must be posted as a ledger transaction';
  end if;
  return new;
end;
$$;

create or replace function public.validate_savings_transaction()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_savings numeric(14, 2);
  v_committed numeric(14, 2);
begin
  select savings into v_savings
  from public.members
  where member_no = new.member_no
  for update;
  if not found then
    raise exception 'Savings transaction must reference an existing member';
  end if;
  if new.direction = 'Out' then
    select coalesce(sum(amount), 0) into v_committed
    from public.guarantees
    where member_no = new.member_no and status in ('Accepted', 'Called');
    if new.amount > v_savings - v_committed then
      raise exception 'Withdrawal would reduce available savings below active guarantor commitments';
    end if;
  end if;
  new.created_by := coalesce(new.created_by, (select auth.uid()));
  return new;
end;
$$;

create or replace function public.post_savings_transaction()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if coalesce(current_setting('app.savings_backfill', true), '') = 'true' then
    return new;
  end if;
  perform set_config('app.savings_system_write', 'true', true);
  update public.members
  set savings = savings + case when new.direction = 'In' then new.amount else -new.amount end
  where member_no = new.member_no;
  perform set_config('app.savings_system_write', 'false', true);
  return new;
end;
$$;

create or replace function public.protect_savings_transaction()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  raise exception 'Savings transactions are append-only; post a correcting transaction instead';
end;
$$;

create or replace function public.enforce_attendance_clock()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_role text;
  v_name text;
  v_profile_employee_id uuid;
  v_start timestamp;
  v_end timestamp;
begin
  select role, full_name, employee_id into v_role, v_name, v_profile_employee_id
  from public.staff_profiles
  where user_id = (select auth.uid()) and status = 'active';

  if v_role is null then
    raise exception 'An active staff profile is required for attendance actions';
  end if;

  if v_role = 'staff' then
    if tg_op = 'INSERT' then
      if v_profile_employee_id is null or new.employee_id is distinct from v_profile_employee_id then
        raise exception 'Ask HR to link your active employee profile before clocking attendance';
      end if;
      select name into new.employee from public.employees where id = new.employee_id and status = 'Active';
      if not found then raise exception 'Attendance requires an active employee profile'; end if;
      new.user_id := (select auth.uid());
      new.work_date := (now() at time zone 'Africa/Nairobi')::date;
      new.clock_in := (now() at time zone 'Africa/Nairobi')::time;
      new.clock_out := null;
      new.hours := 0;
      new.status := 'Present';
      return new;
    end if;

    if old.user_id <> (select auth.uid()) or old.employee_id is distinct from v_profile_employee_id or old.clock_out is not null
      or new.employee <> old.employee or new.user_id is distinct from old.user_id
      or new.employee_id is distinct from old.employee_id
      or new.work_date <> old.work_date or new.clock_in is distinct from old.clock_in
      or new.hours <> old.hours or new.status <> old.status
      or new.clock_out is null then
      raise exception 'Staff may only clock out their own open attendance record';
    end if;
    new.clock_out := (now() at time zone 'Africa/Nairobi')::time;
    v_start := old.work_date + old.clock_in;
    v_end := old.work_date + new.clock_out;
    if v_end < v_start then
      v_end := v_end + interval '1 day';
    end if;
    new.hours := round(extract(epoch from (v_end - v_start)) / 3600, 2);
    return new;
  end if;

  if tg_op = 'INSERT' then
    select name into new.employee from public.employees where id = new.employee_id and status = 'Active';
    if not found then raise exception 'Attendance requires an active employee profile'; end if;
    if v_role not in ('owner', 'admin', 'general_manager', 'hr_officer') then
      raise exception 'Your role cannot create attendance records for other employees';
    end if;
    return new;
  end if;

  if v_role not in ('owner', 'admin', 'general_manager', 'hr_officer') then
    raise exception 'Your role cannot correct attendance records';
  end if;
  if length(trim(new.correction_reason)) = 0 then
    raise exception 'HR attendance corrections require a reason';
  end if;
  select name into new.employee from public.employees where id = new.employee_id and status = 'Active';
  if not found then raise exception 'Attendance requires an active employee profile'; end if;
  new.corrected_by := (select auth.uid());
  new.corrected_at := now();
  return new;
end;
$$;

create or replace function public.record_attendance_correction()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.corrected_by is not null then
    insert into public.attendance_corrections (attendance_id, corrected_by, reason, before_state, after_state)
    values (new.id, new.corrected_by, new.correction_reason, to_jsonb(old), to_jsonb(new));
  end if;
  return new;
end;
$$;

create or replace function public.touch_attendance_review_settings()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  new.updated_by := (select auth.uid());
  new.updated_at := now();
  return new;
end;
$$;

create or replace function public.validate_loan_application()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_product public.loan_products%rowtype;
  v_covered numeric(14, 2);
  v_required numeric(14, 2);
  v_was_disbursed boolean := false;
  v_member_name text;
  v_member_status text;
begin
  if tg_op = 'UPDATE' then
    v_was_disbursed := old.status = 'Disbursed';
    if v_was_disbursed and coalesce(current_setting('app.loan_system_write', true), '') <> 'true' then
      raise exception 'A disbursed loan application cannot be edited';
    end if;
    if coalesce(current_setting('app.loan_system_write', true), '') <> 'true' and not (
      (old.status = 'Draft' and new.status in ('Draft', 'Submitted', 'Rejected'))
      or (old.status = 'Submitted' and new.status in ('Under review', 'Rejected'))
      or (old.status = 'Under review' and new.status in ('Approved', 'Rejected'))
      or (old.status = 'Approved' and new.status = 'Disbursed')
    ) then
      raise exception 'Invalid loan application stage transition';
    end if;
  elsif new.status not in ('Draft', 'Submitted') then
    raise exception 'New loan applications must start as Draft or Submitted';
  end if;
  if new.status in ('Current', 'In arrears', 'Cleared') and coalesce(current_setting('app.loan_system_write', true), '') <> 'true' then
    raise exception 'Loan servicing status is system-managed from repayment schedule activity';
  end if;

  if new.status = 'Approved' and not exists (
    select 1 from public.staff_profiles
    where user_id = (select auth.uid())
      and status = 'active'
      and role in ('owner', 'admin', 'general_manager', 'credit_officer')
  ) then
    raise exception 'Only an owner or general manager may approve a loan';
  end if;
  if new.status = 'Disbursed' and not exists (
    select 1 from public.staff_profiles
    where user_id = (select auth.uid())
      and status = 'active'
      and role in ('owner', 'admin', 'general_manager', 'finance_officer')
  ) then
    raise exception 'Only finance, the owner, or a general manager may disburse a loan';
  end if;
  if new.status = 'Disbursed' and exists (
    select 1 from public.staff_profiles
    where user_id = (select auth.uid())
      and status = 'active'
      and role = 'credit_officer'
  ) then
    raise exception 'Credit officers may approve but cannot disburse loans';
  end if;
  if exists (
    select 1 from public.staff_profiles
    where user_id = (select auth.uid())
      and status = 'active'
      and role = 'finance_officer'
      and coalesce(current_setting('app.loan_system_write', true), '') <> 'true'
  ) then
    if tg_op <> 'UPDATE' then
      raise exception 'Finance may only disburse an approved application without changing its terms';
    end if;
    if old.status <> 'Approved' or new.status <> 'Disbursed'
      or new.loan_reference <> old.loan_reference
      or new.borrower <> old.borrower
      or new.member_no <> old.member_no
      or new.product_name <> old.product_name
      or new.principal <> old.principal
      or new.term_months <> old.term_months then
      raise exception 'Finance may only disburse an approved application without changing its terms';
    end if;
  end if;

  select name, status into v_member_name, v_member_status
  from public.members
  where member_no = new.member_no;
  if not found or v_member_status <> 'Active' or lower(trim(new.borrower)) <> lower(trim(v_member_name)) then
    raise exception 'Loan borrower must be an active member with a matching registered name';
  end if;

  select * into v_product
  from public.loan_products
  where name = new.product_name and status = 'Active';
  if not found then
    raise exception 'An active loan product is required';
  end if;
  if new.principal > v_product.max_amount or new.term_months > v_product.term_months then
    raise exception 'Requested principal or term exceeds the active product limit';
  end if;
  if new.status in ('Approved', 'Disbursed', 'Current', 'In arrears', 'Cleared') then
    select coalesce(sum(amount), 0) into v_covered
    from public.guarantees
    where loan_reference = new.loan_reference and status in ('Accepted', 'Called');
    v_required := new.principal * v_product.guarantor_coverage_ratio;
    if v_covered < v_required then
      raise exception 'Insufficient accepted guarantees: secured %, required %', v_covered, v_required;
    end if;
    if new.status = 'Disbursed' and new.first_due_date < current_date then
      raise exception 'First repayment due date must not be in the past at disbursement';
    end if;
  end if;

  if new.status = 'Disbursed' and not v_was_disbursed then
    if coalesce(new.cash_account, '') = '' then
      raise exception 'Select an active cash account before disbursement';
    end if;
    insert into public.cash_movements (account_name, direction, category, description, amount, reference)
    values (new.cash_account, 'Out', 'Loan disbursement', 'Disbursement for ' || new.loan_reference, new.principal, new.loan_reference);
    new.disbursed_at := now();
  end if;
  return new;
end;
$$;

create or replace function public.create_loan_schedule()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_product public.loan_products%rowtype;
  v_periods_per_year integer;
  v_count integer;
  v_period_rate numeric;
  v_flat_interest numeric;
  v_installment numeric;
  v_balance numeric;
  v_interest numeric;
  v_principal numeric;
  v_due_date date;
  v_index integer;
begin
  if new.status <> 'Disbursed' or old.status = 'Disbursed' then
    return new;
  end if;

  select * into v_product
  from public.loan_products
  where name = new.product_name;
  v_periods_per_year := case v_product.repayment_frequency
    when 'monthly' then 12
    when 'fortnightly' then 26
    else 52
  end;
  v_count := case v_product.repayment_frequency
    when 'monthly' then new.term_months
    when 'fortnightly' then ceil(new.term_months * 26.0 / 12)::integer
    else ceil(new.term_months * 52.0 / 12)::integer
  end;
  v_period_rate := v_product.interest_rate / 100 / v_periods_per_year;
  v_flat_interest := case when v_product.interest_method = 'flat'
    then round(new.principal * v_product.interest_rate / 100 * new.term_months / 12, 2)
    else 0
  end;
  v_installment := case
    when v_product.interest_method = 'reducing_balance' and v_period_rate > 0
      then round(new.principal * v_period_rate / (1 - power(1 + v_period_rate, -v_count)), 2)
    else round((new.principal + v_flat_interest) / v_count, 2)
  end;
  v_balance := new.principal;
  perform set_config('app.loan_system_write', 'true', true);

  for v_index in 1..v_count loop
    v_interest := case
      when v_product.interest_method = 'flat' then round(v_flat_interest / v_count, 2)
      when v_product.interest_method = 'reducing_balance' then round(v_balance * v_period_rate, 2)
      else 0
    end;
    v_principal := case when v_index = v_count then v_balance
      else least(v_balance, round(v_installment - v_interest, 2))
    end;
    v_due_date := case v_product.repayment_frequency
      when 'monthly' then (new.first_due_date + make_interval(months => v_index - 1))::date
      when 'fortnightly' then new.first_due_date + ((v_index - 1) * 14)
      else new.first_due_date + ((v_index - 1) * 7)
    end;
    insert into public.loan_installments (
      loan_reference, installment_no, due_date, principal_due, interest_due
    ) values (
      new.loan_reference, v_index, v_due_date, v_principal, v_interest
    );
    v_balance := round(v_balance - v_principal, 2);
  end loop;

  perform set_config('app.loan_system_write', 'false', true);
  return new;
end;
$$;

create or replace function public.validate_loan_repayment()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_remaining numeric(14, 2);
  v_principal_allocated numeric(14, 2) := 0;
  v_interest_allocated numeric(14, 2) := 0;
  v_interest_due numeric(14, 2);
  v_principal_due numeric(14, 2);
  v_allow_advance boolean := false;
  v_has_schedule boolean;
  v_installment record;
  v_borrower text;
begin
  if new.amount <= 0 or length(trim(new.reference)) = 0 then
    raise exception 'Repayment amount and unique receipt reference are required';
  end if;
  select application.borrower, product.allow_advance_payments into v_borrower, v_allow_advance
  from public.loan_applications application
  join public.loan_products product on product.name = application.product_name
  where application.loan_reference = new.loan_reference
    and application.status in ('Disbursed', 'Current', 'In arrears', 'Cleared');
  if not found or lower(trim(v_borrower)) <> lower(trim(new.borrower)) then
    raise exception 'Repayment must reference a disbursed loan and the matching borrower';
  end if;

  select exists (
    select 1 from public.loan_installments where loan_reference = new.loan_reference
  ) into v_has_schedule;
  if not v_has_schedule then raise exception 'A repayment schedule must exist before a payment can be posted'; end if;

  v_remaining := new.amount;
  for v_installment in
    select id, principal_due - principal_paid as principal_left,
           interest_due - interest_paid as interest_left
    from public.loan_installments
    where loan_reference = new.loan_reference
      and (v_allow_advance or due_date <= new.date)
    order by installment_no
    for update
  loop
    v_interest_due := least(v_remaining, v_installment.interest_left);
    v_remaining := v_remaining - v_interest_due;
    v_interest_allocated := v_interest_allocated + v_interest_due;
    v_principal_due := least(v_remaining, v_installment.principal_left);
    v_remaining := v_remaining - v_principal_due;
    v_principal_allocated := v_principal_allocated + v_principal_due;
    exit when v_remaining = 0;
  end loop;
  new.principal_paid := v_principal_allocated;
  new.interest_paid := v_interest_allocated;
  new.overpayment_to_savings := v_remaining;
  return new;
end;
$$;

create or replace function public.post_loan_repayment()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_account text;
  v_installment record;
  v_remaining numeric(14, 2);
  v_principal_paid numeric(14, 2);
  v_interest_paid numeric(14, 2);
  v_unpaid_count integer;
  v_savings_reference text;
  v_allow_advance boolean := false;
begin
  select application.cash_account, product.allow_advance_payments
  into v_account, v_allow_advance
  from public.loan_applications application
  join public.loan_products product on product.name = application.product_name
  where application.loan_reference = new.loan_reference
    and application.status in ('Disbursed', 'Current', 'In arrears', 'Cleared');
  if not found or v_account = '' then
    raise exception 'Repayment requires a disbursed loan with a linked cash account';
  end if;
  insert into public.cash_movements (account_name, direction, category, description, amount, date, reference)
  values (v_account, 'In', 'Loan repayment', 'Repayment for ' || new.loan_reference, new.amount, new.date, new.reference);

  v_remaining := new.principal_paid + new.interest_paid;
  perform set_config('app.loan_system_write', 'true', true);
  for v_installment in
    select id, principal_due - principal_paid as principal_left,
           interest_due - interest_paid as interest_left
    from public.loan_installments
    where loan_reference = new.loan_reference
      and (v_allow_advance or due_date <= new.date)
    order by installment_no
    for update
  loop
    v_interest_paid := least(v_remaining, v_installment.interest_left);
    v_remaining := v_remaining - v_interest_paid;
    v_principal_paid := least(v_remaining, v_installment.principal_left);
    v_remaining := v_remaining - v_principal_paid;
    if v_principal_paid > 0 or v_interest_paid > 0 then
      update public.loan_installments
      set principal_paid = principal_paid + v_principal_paid,
          interest_paid = interest_paid + v_interest_paid,
          status = case
            when principal_paid + v_principal_paid = principal_due
              and interest_paid + v_interest_paid = interest_due then 'Paid'
            else 'Partial'
          end
      where id = v_installment.id;
    end if;
    exit when v_remaining = 0;
  end loop;

  select count(*) into v_unpaid_count
  from public.loan_installments
  where loan_reference = new.loan_reference
    and (principal_paid < principal_due or interest_paid < interest_due);
  update public.loan_applications
  set status = case
    when v_unpaid_count = 0 then 'Cleared'
    when exists (
      select 1 from public.loan_installments
      where loan_reference = new.loan_reference
        and due_date < current_date
        and (principal_paid < principal_due or interest_paid < interest_due)
    ) then 'In arrears'
    else 'Current'
  end
  where loan_reference = new.loan_reference;
  perform set_config('app.loan_system_write', 'false', true);
  if new.overpayment_to_savings > 0 then
    select member_no into v_savings_reference
    from public.loan_applications
    where loan_reference = new.loan_reference;
    insert into public.savings_transactions (
      member_no, transaction_type, direction, amount, date, reference, description
    ) values (
      v_savings_reference, 'Loan overpayment', 'In', new.overpayment_to_savings,
      new.date, new.reference || ':SAVINGS',
      'Excess from loan repayment ' || new.reference
    );
  end if;
  return new;
end;
$$;

create or replace function public.validate_loan_repayment_reversal()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_loan_reference text;
  v_actor_role text;
begin
  select role into v_actor_role
  from public.staff_profiles
  where user_id = (select auth.uid()) and status = 'active';
  if v_actor_role is null then raise exception 'An active staff profile is required'; end if;

  if tg_op = 'INSERT' then
    if new.status <> 'Pending' then raise exception 'Reversal requests must start pending'; end if;
    if v_actor_role not in ('owner', 'admin', 'general_manager', 'finance_officer') then
      raise exception 'Only Finance, an Owner, or a General Manager may request a repayment reversal';
    end if;
    select loan_reference into v_loan_reference
    from public.loan_repayments
    where id = new.repayment_id
    for update;
    if not found then raise exception 'Select an existing posted repayment'; end if;
    if exists (
      select 1 from public.loan_repayment_reversals
      where repayment_id = new.repayment_id and status in ('Pending', 'Approved')
    ) then raise exception 'This repayment already has an active or approved reversal request'; end if;
    new.loan_reference := v_loan_reference;
    new.requested_by := (select auth.uid());
    new.approved_by := null;
    new.approved_at := null;
    return new;
  end if;

  if old.status <> 'Pending' or new.status not in ('Approved', 'Rejected')
    or new.id is distinct from old.id
    or new.repayment_id is distinct from old.repayment_id
    or new.loan_reference is distinct from old.loan_reference
    or new.reason is distinct from old.reason
    or new.requested_by is distinct from old.requested_by
    or new.created_at is distinct from old.created_at then
    raise exception 'Reversal requests are immutable except for a pending approval decision';
  end if;
  if v_actor_role not in ('owner', 'admin', 'general_manager') then
    raise exception 'Only an Owner or General Manager may approve or reject a reversal';
  end if;
  if new.requested_by = (select auth.uid()) then
    raise exception 'A reversal requester cannot decide their own request';
  end if;
  perform 1 from public.loan_repayments where id = new.repayment_id for update;
  new.approved_by := (select auth.uid());
  new.approved_at := now();
  return new;
end;
$$;

create or replace function public.apply_loan_repayment_reversal()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_payment public.loan_repayments%rowtype;
  v_account text;
  v_member_no text;
  v_allow_advance boolean;
  v_payment_row record;
  v_installment record;
  v_remaining numeric(14, 2);
  v_interest_paid numeric(14, 2);
  v_principal_paid numeric(14, 2);
  v_unpaid_count integer;
begin
  if new.status <> 'Approved' or old.status = 'Approved' then return new; end if;

  select * into v_payment from public.loan_repayments where id = new.repayment_id;
  select application.cash_account, application.member_no, product.allow_advance_payments
  into v_account, v_member_no, v_allow_advance
  from public.loan_applications application
  join public.loan_products product on product.name = application.product_name
  where application.loan_reference = new.loan_reference
  for update of application;

  if not found then raise exception 'Loan account for this repayment no longer exists'; end if;
  if exists (
    select 1 from public.guarantees
    where loan_reference = new.loan_reference and status = 'Released'
  ) then
    raise exception 'A repayment cannot be reversed after its loan guarantees have been released';
  end if;
  if exists (
    select 1
    from public.loan_repayments later_payment
    where later_payment.loan_reference = new.loan_reference
      and (later_payment.created_at, later_payment.id) > (v_payment.created_at, v_payment.id)
      and not exists (
        select 1 from public.loan_repayment_reversals prior_reversal
        where prior_reversal.repayment_id = later_payment.id
          and prior_reversal.status = 'Approved'
      )
  ) then
    raise exception 'Reverse repayments in reverse posting order; a newer payment is still active';
  end if;

  insert into public.cash_movements (account_name, direction, category, description, amount, date, reference)
  values (v_account, 'Out', 'Loan repayment reversal', 'Reversal for repayment ' || v_payment.reference, v_payment.amount, current_date, 'REVERSAL:' || new.id);
  if v_payment.overpayment_to_savings > 0 then
    insert into public.savings_transactions (
      member_no, transaction_type, direction, amount, date, reference, description
    ) values (
      v_member_no, 'Adjustment', 'Out', v_payment.overpayment_to_savings,
      current_date, 'REVERSAL:' || new.id || ':SAVINGS',
      'Reverse excess savings credit from repayment ' || v_payment.reference
    );
  end if;

  perform set_config('app.loan_system_write', 'true', true);
  update public.loan_installments
  set principal_paid = 0, interest_paid = 0, status = 'Due'
  where loan_reference = new.loan_reference;

  for v_payment_row in
    select payment.*
    from public.loan_repayments payment
    where payment.loan_reference = new.loan_reference
      and not exists (
        select 1 from public.loan_repayment_reversals reversal
        where reversal.repayment_id = payment.id and reversal.status = 'Approved'
      )
    order by payment.created_at, payment.id
  loop
    v_remaining := v_payment_row.principal_paid + v_payment_row.interest_paid;
    for v_installment in
      select id, principal_due - principal_paid as principal_left,
             interest_due - interest_paid as interest_left
      from public.loan_installments
      where loan_reference = new.loan_reference
        and (v_allow_advance or due_date <= v_payment_row.date)
      order by installment_no
      for update
    loop
      v_interest_paid := least(v_remaining, v_installment.interest_left);
      v_remaining := v_remaining - v_interest_paid;
      v_principal_paid := least(v_remaining, v_installment.principal_left);
      v_remaining := v_remaining - v_principal_paid;
      if v_interest_paid > 0 or v_principal_paid > 0 then
        update public.loan_installments
        set interest_paid = interest_paid + v_interest_paid,
            principal_paid = principal_paid + v_principal_paid,
            status = case
              when interest_paid + v_interest_paid = interest_due
                and principal_paid + v_principal_paid = principal_due then 'Paid'
              else 'Partial'
            end
        where id = v_installment.id;
      end if;
      exit when v_remaining = 0;
    end loop;
  end loop;

  select count(*) into v_unpaid_count
  from public.loan_installments
  where loan_reference = new.loan_reference
    and (principal_paid < principal_due or interest_paid < interest_due);
  update public.loan_applications
  set status = case
    when v_unpaid_count = 0 then 'Cleared'
    when exists (
      select 1 from public.loan_installments
      where loan_reference = new.loan_reference
        and due_date < current_date
        and (principal_paid < principal_due or interest_paid < interest_due)
    ) then 'In arrears'
    else 'Current'
  end
  where loan_reference = new.loan_reference;
  perform set_config('app.loan_system_write', 'false', true);
  return new;
end;
$$;

create or replace function public.prevent_loan_repayment_reversal_mutation()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  raise exception 'Repayment reversal requests cannot be deleted';
end;
$$;

drop trigger if exists cash_movement_validate on public.cash_movements;
create trigger cash_movement_validate before insert on public.cash_movements
for each row execute function public.validate_cash_movement();
drop trigger if exists cash_account_balance_protect on public.cash_accounts;
create trigger cash_account_balance_protect before update on public.cash_accounts
for each row execute function public.protect_cash_account_balance();
drop trigger if exists cash_movement_immutable on public.cash_movements;
create trigger cash_movement_immutable before update or delete on public.cash_movements
for each row execute function public.prevent_cash_movement_mutation();
drop trigger if exists unit_cashflow_post on public.unit_cashflows;
create trigger unit_cashflow_post after insert on public.unit_cashflows
for each row execute function public.post_unit_cashflow();
drop trigger if exists unit_cashflow_immutable on public.unit_cashflows;
create trigger unit_cashflow_immutable before update or delete on public.unit_cashflows
for each row execute function public.prevent_cash_movement_mutation();
drop trigger if exists guarantee_commitment_validate on public.guarantees;
create trigger guarantee_commitment_validate before insert or update or delete on public.guarantees
for each row execute function public.validate_guarantee_commitment();
drop trigger if exists member_guarantor_savings_protect on public.members;
create trigger member_guarantor_savings_protect before update of savings, status on public.members
for each row execute function public.protect_guarantor_savings();
drop trigger if exists member_savings_insert_protect on public.members;
create trigger member_savings_insert_protect before insert on public.members
for each row execute function public.protect_member_savings_insert();
drop trigger if exists savings_transaction_validate on public.savings_transactions;
create trigger savings_transaction_validate before insert on public.savings_transactions
for each row execute function public.validate_savings_transaction();
drop trigger if exists savings_transaction_post on public.savings_transactions;
create trigger savings_transaction_post after insert on public.savings_transactions
for each row execute function public.post_savings_transaction();
drop trigger if exists savings_transaction_immutable on public.savings_transactions;
create trigger savings_transaction_immutable before update or delete on public.savings_transactions
for each row execute function public.protect_savings_transaction();
drop trigger if exists attendance_clock_enforce on public.attendance;
create trigger attendance_clock_enforce before insert or update on public.attendance
for each row execute function public.enforce_attendance_clock();
drop trigger if exists attendance_correction_record on public.attendance;
create trigger attendance_correction_record after update on public.attendance
for each row execute function public.record_attendance_correction();
drop trigger if exists attendance_review_settings_touch on public.attendance_review_settings;
create trigger attendance_review_settings_touch before update on public.attendance_review_settings
for each row execute function public.touch_attendance_review_settings();
do $$
declare
  v_member record;
begin
  for v_member in
    select id, member_no, savings
    from public.members
    where savings > 0
      and not exists (
        select 1 from public.savings_transactions transaction
        where transaction.member_no = members.member_no
      )
  loop
    perform set_config('app.savings_backfill', 'true', true);
    insert into public.savings_transactions (
      member_no, transaction_type, direction, amount, date, reference, description
    ) values (
      v_member.member_no, 'Opening balance', 'In', v_member.savings, current_date,
      'OPENING:' || v_member.member_no, 'Opening balance transferred into the auditable savings ledger.'
    ) on conflict (reference) do nothing;
    perform set_config('app.savings_backfill', 'false', true);
  end loop;
end;
$$;
drop trigger if exists loan_application_validate on public.loan_applications;
create trigger loan_application_validate before insert or update on public.loan_applications
for each row execute function public.validate_loan_application();
drop trigger if exists loan_schedule_create on public.loan_applications;
create trigger loan_schedule_create after update of status on public.loan_applications
for each row execute function public.create_loan_schedule();
drop trigger if exists loan_installment_managed on public.loan_installments;
create trigger loan_installment_managed before insert or update or delete on public.loan_installments
for each row execute function public.guard_installment_mutation();
drop trigger if exists loan_repayment_validate on public.loan_repayments;
create trigger loan_repayment_validate before insert on public.loan_repayments
for each row execute function public.validate_loan_repayment();
drop trigger if exists loan_repayment_post on public.loan_repayments;
create trigger loan_repayment_post after insert on public.loan_repayments
for each row execute function public.post_loan_repayment();
drop trigger if exists loan_repayment_reversal_validate on public.loan_repayment_reversals;
create trigger loan_repayment_reversal_validate before insert or update on public.loan_repayment_reversals
for each row execute function public.validate_loan_repayment_reversal();
drop trigger if exists loan_repayment_reversal_apply on public.loan_repayment_reversals;
create trigger loan_repayment_reversal_apply after update on public.loan_repayment_reversals
for each row execute function public.apply_loan_repayment_reversal();
drop trigger if exists loan_repayment_reversal_immutable on public.loan_repayment_reversals;
create trigger loan_repayment_reversal_immutable before delete on public.loan_repayment_reversals
for each row execute function public.prevent_loan_repayment_reversal_mutation();
drop trigger if exists loan_repayment_immutable on public.loan_repayments;
create trigger loan_repayment_immutable before update or delete on public.loan_repayments
for each row execute function public.prevent_cash_movement_mutation();

alter table public.members enable row level security;
alter table public.savings_transactions enable row level security;
alter table public.staff_profiles enable row level security;
alter table public.employees enable row level security;
alter table public.loans enable row level security;
alter table public.financial_entries enable row level security;
alter table public.cleaning_logs enable row level security;
alter table public.contacts enable row level security;
alter table public.managed_units enable row level security;
alter table public.assets enable row level security;
alter table public.unit_cashflows enable row level security;
alter table public.loan_products enable row level security;
alter table public.loan_applications enable row level security;
alter table public.guarantees enable row level security;
alter table public.loan_installments enable row level security;
alter table public.loan_repayments enable row level security;
alter table public.loan_repayment_reversals enable row level security;
alter table public.cash_accounts enable row level security;
alter table public.cash_movements enable row level security;
alter table public.attendance enable row level security;
alter table public.attendance_corrections enable row level security;
alter table public.attendance_review_settings enable row level security;
alter table public.staff_expenses enable row level security;
alter table public.internal_threads enable row level security;
alter table public.internal_thread_replies enable row level security;

grant usage on schema public to authenticated;
revoke all on table public.staff_profiles from anon, public;
revoke all on table public.internal_threads, public.internal_thread_replies from anon, public;
revoke all on table public.members, public.employees, public.loans, public.financial_entries, public.cleaning_logs, public.contacts from anon, public;
revoke all on table public.savings_transactions, public.managed_units, public.assets, public.unit_cashflows, public.loan_products, public.loan_applications, public.guarantees, public.loan_installments, public.loan_repayments, public.loan_repayment_reversals, public.cash_accounts, public.cash_movements, public.attendance, public.attendance_corrections, public.attendance_review_settings, public.staff_expenses from anon, public;
grant select, update on table public.staff_profiles to authenticated;
grant select, insert, update on table public.internal_threads to authenticated;
grant select, insert on table public.internal_thread_replies to authenticated;
grant select, insert, update, delete on table public.members, public.savings_transactions, public.employees, public.loans, public.financial_entries, public.cleaning_logs, public.contacts, public.managed_units, public.assets, public.unit_cashflows, public.loan_products, public.loan_applications, public.guarantees, public.loan_repayments, public.loan_repayment_reversals, public.cash_accounts, public.cash_movements, public.attendance, public.attendance_review_settings, public.staff_expenses to authenticated;
grant select on table public.attendance_corrections to authenticated;
grant select on table public.loan_installments to authenticated;

drop policy if exists "authenticated users read own staff profile" on public.staff_profiles;
create policy "authenticated users read own staff profile"
  on public.staff_profiles for select to authenticated
  using (
    user_id = (select auth.uid())
    or (select public.is_active_staff_admin())
    or (select public.is_active_staff_hr())
  );
drop policy if exists "active admins update staff profiles" on public.staff_profiles;
create policy "active admins update staff profiles"
  on public.staff_profiles for update to authenticated
  using ((select public.is_active_staff_admin()))
  with check ((select public.is_active_staff_admin()));
drop policy if exists "active HR links employee profiles" on public.staff_profiles;
create policy "active HR links employee profiles"
  on public.staff_profiles for update to authenticated
  using (
    (select public.is_active_staff_hr())
  )
  with check (
    (select public.is_active_staff_hr())
  );
drop policy if exists internal_threads_participant_read on public.internal_threads;
create policy internal_threads_participant_read on public.internal_threads
  for select to authenticated using (
    exists (
      select 1 from public.staff_profiles actor
      where actor.user_id = (select auth.uid())
        and actor.status = 'active'
        and (
          actor.role in ('owner', 'admin')
          or actor.role = internal_threads.target_role
          or internal_threads.created_by = actor.user_id
        )
    )
  );
drop policy if exists internal_threads_active_create on public.internal_threads;
create policy internal_threads_active_create on public.internal_threads
  for insert to authenticated with check (
    created_by = (select auth.uid())
    and (select public.is_active_staff())
  );
drop policy if exists internal_threads_assigned_update on public.internal_threads;
create policy internal_threads_assigned_update on public.internal_threads
  for update to authenticated using (
    exists (
      select 1 from public.staff_profiles actor
      where actor.user_id = (select auth.uid())
        and actor.status = 'active'
        and (
          actor.role in ('owner', 'admin')
          or actor.role = internal_threads.target_role
        )
    )
  ) with check (
    exists (
      select 1 from public.staff_profiles actor
      where actor.user_id = (select auth.uid())
        and actor.status = 'active'
        and (
          actor.role in ('owner', 'admin')
          or actor.role = internal_threads.target_role
        )
    )
  );
drop policy if exists internal_thread_replies_participant_read on public.internal_thread_replies;
create policy internal_thread_replies_participant_read on public.internal_thread_replies
  for select to authenticated using (
    exists (
      select 1 from public.internal_threads thread
      where thread.id = internal_thread_replies.thread_id
    )
  );
drop policy if exists internal_thread_replies_participant_create on public.internal_thread_replies;
create policy internal_thread_replies_participant_create on public.internal_thread_replies
  for insert to authenticated with check (
    sender_id = (select auth.uid())
    and exists (
      select 1 from public.internal_threads thread
      where thread.id = internal_thread_replies.thread_id
    )
  );
drop policy if exists attendance_self_read on public.attendance;
create policy attendance_self_read on public.attendance
  for select to authenticated
  using (
    user_id = (select auth.uid())
    and exists (
      select 1 from public.staff_profiles
      where user_id = (select auth.uid()) and role = 'staff' and status = 'active'
    )
  );
drop policy if exists attendance_self_insert on public.attendance;
create policy attendance_self_insert on public.attendance
  for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and exists (
      select 1 from public.staff_profiles
      where user_id = (select auth.uid()) and role = 'staff' and status = 'active'
    )
  );
drop policy if exists attendance_self_update on public.attendance;
create policy attendance_self_update on public.attendance
  for update to authenticated
  using (
    user_id = (select auth.uid())
    and exists (
      select 1 from public.staff_profiles
      where user_id = (select auth.uid()) and role = 'staff' and status = 'active'
    )
  )
  with check (
    user_id = (select auth.uid())
    and exists (
      select 1 from public.staff_profiles
      where user_id = (select auth.uid()) and role = 'staff' and status = 'active'
    )
  );
revoke all on function public.is_active_staff() from public, anon;
revoke all on function public.is_active_staff_admin() from public, anon;
revoke all on function public.is_active_staff_hr() from public, anon;
revoke all on function public.has_workspace_permission(text, text) from public, anon;
grant execute on function public.is_active_staff() to authenticated;
grant execute on function public.is_active_staff_admin() to authenticated;
grant execute on function public.is_active_staff_hr() to authenticated;
grant execute on function public.has_workspace_permission(text, text) to authenticated;

drop policy if exists "authenticated users manage members" on public.members;
drop policy if exists "active staff manage members" on public.members;
create policy "active staff manage members" on public.members for all to authenticated using ((select public.is_active_staff())) with check ((select public.is_active_staff()));
drop policy if exists "authenticated users manage employees" on public.employees;
drop policy if exists "active staff manage employees" on public.employees;
create policy "active staff manage employees" on public.employees for all to authenticated using ((select public.is_active_staff())) with check ((select public.is_active_staff()));
drop policy if exists "authenticated users manage loans" on public.loans;
drop policy if exists "active staff manage loans" on public.loans;
drop policy if exists "authenticated users manage financial entries" on public.financial_entries;
drop policy if exists "active staff manage financial entries" on public.financial_entries;
create policy "active staff manage financial entries" on public.financial_entries for all to authenticated using ((select public.is_active_staff())) with check ((select public.is_active_staff()));
drop policy if exists "authenticated users manage cleaning logs" on public.cleaning_logs;
drop policy if exists "active staff manage cleaning logs" on public.cleaning_logs;
create policy "active staff manage cleaning logs" on public.cleaning_logs for all to authenticated using ((select public.is_active_staff())) with check ((select public.is_active_staff()));
drop policy if exists "authenticated users manage contacts" on public.contacts;
drop policy if exists "active staff manage contacts" on public.contacts;
create policy "active staff manage contacts" on public.contacts for all to authenticated using ((select public.is_active_staff())) with check ((select public.is_active_staff()));

do $workspace_policies$
declare
  v_table text;
begin
  foreach v_table in array array[
    'members', 'savings_transactions', 'employees', 'financial_entries', 'cleaning_logs', 'contacts',
    'managed_units', 'assets', 'unit_cashflows', 'loan_products', 'loan_applications',
    'guarantees', 'loan_repayments', 'loan_repayment_reversals', 'cash_accounts', 'cash_movements', 'attendance', 'attendance_review_settings', 'staff_expenses'
  ]
  loop
    execute format('drop policy if exists %I on public.%I', 'active staff manage ' || v_table, v_table);
    execute format('drop policy if exists %I on public.%I', 'authenticated users manage ' || v_table, v_table);
    execute format('drop policy if exists %I on public.%I', v_table || '_workspace_read', v_table);
    execute format('drop policy if exists %I on public.%I', v_table || '_workspace_insert', v_table);
    execute format('drop policy if exists %I on public.%I', v_table || '_workspace_update', v_table);
    execute format('drop policy if exists %I on public.%I', v_table || '_workspace_delete', v_table);
    execute format(
      'create policy %I on public.%I for select to authenticated using ((select public.has_workspace_permission(%L, %L)))',
      v_table || '_workspace_read', v_table, v_table, 'read'
    );
    execute format(
      'create policy %I on public.%I for insert to authenticated with check ((select public.has_workspace_permission(%L, %L)))',
      v_table || '_workspace_insert', v_table, v_table, 'write'
    );
    execute format(
      'create policy %I on public.%I for update to authenticated using ((select public.has_workspace_permission(%L, %L))) with check ((select public.has_workspace_permission(%L, %L)))',
      v_table || '_workspace_update', v_table, v_table, 'write', v_table, 'write'
    );
    execute format(
      'create policy %I on public.%I for delete to authenticated using ((select public.has_workspace_permission(%L, %L)))',
      v_table || '_workspace_delete', v_table, v_table, 'write'
    );
  end loop;
end
$workspace_policies$;
drop policy if exists loans_workspace_insert on public.loans;
drop policy if exists loans_workspace_update on public.loans;
drop policy if exists loans_workspace_delete on public.loans;
drop policy if exists "active staff manage loans" on public.loans;
drop policy if exists loans_workspace_read on public.loans;
create policy loans_workspace_read on public.loans
  for select to authenticated
  using ((select public.has_workspace_permission('loans', 'read')));
drop policy if exists attendance_corrections_workspace_read on public.attendance_corrections;
create policy attendance_corrections_workspace_read on public.attendance_corrections
  for select to authenticated
  using ((select public.has_workspace_permission('attendance', 'read')));
drop policy if exists loan_installments_workspace_read on public.loan_installments;
create policy loan_installments_workspace_read on public.loan_installments
  for select to authenticated
  using ((select public.has_workspace_permission('loan_installments', 'read')));

create index if not exists loans_due_date_idx on public.loans (due_date);
create index if not exists financial_entries_date_idx on public.financial_entries (date desc);
create index if not exists cleaning_logs_date_idx on public.cleaning_logs (date desc);
create index if not exists guarantees_member_idx on public.guarantees (member_no, status);
create index if not exists loan_applications_stage_idx on public.loan_applications (status);
create index if not exists cash_movements_account_date_idx on public.cash_movements (account_name, date desc);
create index if not exists loan_installments_due_idx on public.loan_installments (loan_reference, due_date);