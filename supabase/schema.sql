create table if not exists public.staff_profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  email text not null default '',
  full_name text not null default '',
  role text not null default 'staff',
  status text not null default 'pending' check (status in ('pending', 'active', 'suspended')),
  approved_by uuid references auth.users (id) on delete set null,
  approved_at timestamptz,
  created_at timestamptz not null default now()
);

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
            or (profile.role = 'finance_officer' and p_area in ('loans', 'loan_applications', 'loan_products', 'guarantees', 'loan_installments', 'loan_repayments', 'members', 'managed_units', 'assets', 'unit_cashflows', 'financial_entries', 'cash_accounts', 'cash_movements', 'staff_expenses'))
            or (profile.role = 'credit_officer' and p_area in ('members', 'loans', 'loan_products', 'loan_applications', 'guarantees', 'loan_installments', 'loan_repayments', 'cash_accounts', 'cash_movements'))
            or (profile.role = 'asset_manager' and p_area in ('managed_units', 'assets', 'unit_cashflows', 'financial_entries'))
            or (profile.role = 'hr_officer' and p_area in ('employees', 'attendance', 'staff_expenses', 'cleaning_logs'))
          )
        )
        or (
          p_action = 'write'
          and (
            profile.role = 'general_manager'
            or (profile.role = 'finance_officer' and p_area in ('financial_entries', 'cash_accounts', 'cash_movements', 'loan_applications', 'loan_repayments', 'staff_expenses'))
            or (profile.role = 'credit_officer' and p_area in ('loan_products', 'loan_applications', 'guarantees', 'loan_repayments'))
            or (profile.role = 'asset_manager' and p_area in ('managed_units', 'assets', 'unit_cashflows'))
            or (profile.role = 'hr_officer' and p_area in ('employees', 'attendance', 'staff_expenses', 'cleaning_logs'))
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
  term_months integer not null check (term_months > 0),
  late_fees_enabled boolean not null default false,
  status text not null default 'Active' check (status in ('Active', 'Inactive')),
  created_at timestamptz not null default now(),
  check (interest_method <> 'none' or interest_rate = 0)
);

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
  date date not null default current_date,
  reference text not null,
  created_at timestamptz not null default now(),
  check (amount = principal_paid + interest_paid)
);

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

create table if not exists public.attendance (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete set null default auth.uid(),
  employee text not null,
  work_date date not null default current_date,
  clock_in time,
  clock_out time,
  hours numeric(6, 2) not null default 0 check (hours >= 0),
  status text not null default 'Present' check (status in ('Present', 'Late', 'Absent', 'Leave')),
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
select 'FoFo 3D printing operation', 'Operating unit', 'FoFo', 'Mombasa, Coast', 0, 0, 'Under valuation'
where not exists (
  select 1 from public.assets where name = 'FoFo 3D printing operation' and managed_unit = 'FoFo'
);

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

create or replace function public.enforce_attendance_clock()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_role text;
  v_name text;
  v_matches integer;
  v_start timestamp;
  v_end timestamp;
begin
  select role, full_name into v_role, v_name
  from public.staff_profiles
  where user_id = (select auth.uid()) and status = 'active';

  if v_role = 'staff' then
    if tg_op = 'INSERT' then
      if new.employee <> v_name then
        raise exception 'Staff can only clock their own attendance record';
      end if;
      new.user_id := (select auth.uid());
      new.work_date := current_date;
      new.clock_in := localtime;
      new.clock_out := null;
      new.hours := 0;
      new.status := 'Present';
      return new;
    end if;

    if old.user_id <> (select auth.uid()) or old.clock_out is not null
      or new.employee <> old.employee or new.user_id is distinct from old.user_id
      or new.work_date <> old.work_date or new.clock_in is distinct from old.clock_in
      or new.hours <> old.hours or new.status <> old.status
      or new.clock_out is null then
      raise exception 'Staff may only clock out their own open attendance record';
    end if;
    new.clock_out := localtime;
    v_start := old.work_date + old.clock_in;
    v_end := old.work_date + new.clock_out;
    if v_end < v_start then
      v_end := v_end + interval '1 day';
    end if;
    new.hours := round(extract(epoch from (v_end - v_start)) / 3600, 2);
    return new;
  end if;

  if tg_op = 'INSERT' and new.user_id = (select auth.uid()) then
    select count(*), min(user_id::text)::uuid into v_matches, new.user_id
    from public.staff_profiles
    where status = 'active' and lower(full_name) = lower(new.employee);
    if v_matches > 1 then
      raise exception 'Employee name matches multiple active staff accounts; resolve the profile mapping first';
    end if;
    if v_matches = 0 then
      new.user_id := null;
    end if;
  end if;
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
      and role in ('owner', 'admin', 'general_manager')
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
  if exists (
    select 1 from public.staff_profiles
    where user_id = (select auth.uid())
      and status = 'active'
      and role = 'credit_officer'
  ) and new.status in ('Approved', 'Disbursed') then
    raise exception 'Credit officers may prepare applications but cannot approve or disburse them';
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
  v_principal_remaining numeric(14, 2);
  v_interest_remaining numeric(14, 2);
  v_borrower text;
begin
  select borrower into v_borrower
  from public.loan_applications
  where loan_reference = new.loan_reference and status in ('Disbursed', 'Current', 'In arrears');
  if not found or lower(trim(v_borrower)) <> lower(trim(new.borrower)) then
    raise exception 'Repayment must reference a disbursed loan and the matching borrower';
  end if;

  perform id
  from public.loan_installments
  where loan_reference = new.loan_reference
  order by installment_no
  for update;

  select coalesce(sum(principal_due - principal_paid), 0),
         coalesce(sum(interest_due - interest_paid), 0)
  into v_principal_remaining, v_interest_remaining
  from public.loan_installments
  where loan_reference = new.loan_reference;

  if new.principal_paid > v_principal_remaining or new.interest_paid > v_interest_remaining then
    raise exception 'Repayment allocation exceeds remaining scheduled principal or interest';
  end if;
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
  v_principal_remaining numeric(14, 2);
  v_interest_remaining numeric(14, 2);
  v_principal_paid numeric(14, 2);
  v_interest_paid numeric(14, 2);
  v_unpaid_count integer;
begin
  select cash_account into v_account
  from public.loan_applications
  where loan_reference = new.loan_reference and status in ('Disbursed', 'Current', 'In arrears');
  if not found or v_account = '' then
    raise exception 'Repayment requires a disbursed loan with a linked cash account';
  end if;
  insert into public.cash_movements (account_name, direction, category, description, amount, date, reference)
  values (v_account, 'In', 'Loan repayment', 'Repayment for ' || new.loan_reference, new.amount, new.date, new.reference);

  v_principal_remaining := new.principal_paid;
  v_interest_remaining := new.interest_paid;
  perform set_config('app.loan_system_write', 'true', true);
  for v_installment in
    select id, principal_due - principal_paid as principal_left,
           interest_due - interest_paid as interest_left
    from public.loan_installments
    where loan_reference = new.loan_reference
    order by installment_no
    for update
  loop
    v_principal_paid := least(v_principal_remaining, v_installment.principal_left);
    v_interest_paid := least(v_interest_remaining, v_installment.interest_left);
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
      v_principal_remaining := v_principal_remaining - v_principal_paid;
      v_interest_remaining := v_interest_remaining - v_interest_paid;
    end if;
    exit when v_principal_remaining = 0 and v_interest_remaining = 0;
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
drop trigger if exists attendance_clock_enforce on public.attendance;
create trigger attendance_clock_enforce before insert or update on public.attendance
for each row execute function public.enforce_attendance_clock();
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
drop trigger if exists loan_repayment_immutable on public.loan_repayments;
create trigger loan_repayment_immutable before update or delete on public.loan_repayments
for each row execute function public.prevent_cash_movement_mutation();

alter table public.members enable row level security;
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
alter table public.cash_accounts enable row level security;
alter table public.cash_movements enable row level security;
alter table public.attendance enable row level security;
alter table public.staff_expenses enable row level security;

grant usage on schema public to authenticated;
revoke all on table public.staff_profiles from anon, public;
revoke all on table public.members, public.employees, public.loans, public.financial_entries, public.cleaning_logs, public.contacts from anon, public;
revoke all on table public.managed_units, public.assets, public.unit_cashflows, public.loan_products, public.loan_applications, public.guarantees, public.loan_installments, public.loan_repayments, public.cash_accounts, public.cash_movements, public.attendance, public.staff_expenses from anon, public;
grant select, update on table public.staff_profiles to authenticated;
grant select, insert, update, delete on table public.members, public.employees, public.loans, public.financial_entries, public.cleaning_logs, public.contacts, public.managed_units, public.assets, public.unit_cashflows, public.loan_products, public.loan_applications, public.guarantees, public.loan_repayments, public.cash_accounts, public.cash_movements, public.attendance, public.staff_expenses to authenticated;
grant select on table public.loan_installments to authenticated;

drop policy if exists "authenticated users read own staff profile" on public.staff_profiles;
create policy "authenticated users read own staff profile"
  on public.staff_profiles for select to authenticated
  using (user_id = (select auth.uid()) or (select public.is_active_staff_admin()));
drop policy if exists "active admins update staff profiles" on public.staff_profiles;
create policy "active admins update staff profiles"
  on public.staff_profiles for update to authenticated
  using ((select public.is_active_staff_admin()))
  with check ((select public.is_active_staff_admin()));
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
revoke all on function public.has_workspace_permission(text, text) from public, anon;
grant execute on function public.is_active_staff() to authenticated;
grant execute on function public.is_active_staff_admin() to authenticated;
grant execute on function public.has_workspace_permission(text, text) to authenticated;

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

do $workspace_policies$
declare
  v_table text;
begin
  foreach v_table in array array[
    'members', 'employees', 'loans', 'financial_entries', 'cleaning_logs', 'contacts',
    'managed_units', 'assets', 'unit_cashflows', 'loan_products', 'loan_applications',
    'guarantees', 'loan_repayments', 'cash_accounts', 'cash_movements', 'attendance', 'staff_expenses'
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