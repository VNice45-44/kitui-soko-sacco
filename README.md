# Kitui Soko Sacco

An operations prototype for a community savings and credit co-operative in Kitui County, Kenya.

## Run locally

```sh
npm install
npm run dev
```

Without Supabase credentials the app opens in demo mode. Records are seeded on first launch and persisted in this browser's local storage. Create, edit, delete, search, and CSV export are available in the operational registers.

## Supabase setup

1. Set `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` in `.env.local` locally and in the matching Vercel deployment environment. Use the URL and publishable/anon key from the same Supabase project.
2. Verify that project is active and that the URL/key in the app target it, then run [`supabase/schema.sql`](supabase/schema.sql) in that project's SQL Editor. The script creates the staff approval table, grants CRUD to `authenticated` only, and replaces the old broad policies with active-staff policies.
3. Existing Auth users are added as pending staff. Promote only the known administrator account for the initial setup, replacing the email below:

	 ```sql
	 update public.staff_profiles
	 set role = 'admin', status = 'active', approved_at = now()
	 where lower(email) = lower('ADMIN_EMAIL')
		 and status = 'pending'
		 and not exists (
			 select 1 from public.staff_profiles
			 where role = 'admin' and status = 'active'
		 );
	 ```

4. Staff can request access from the sign-in screen. New accounts remain pending and cannot access SACCO records until approved. During this pilot, approve requests in the SQL Editor while signed into the correct Supabase project; do not make approval available to public users.
5. Restart the local dev server and confirm sign-in, email confirmation, pending access, and approved access using separate test accounts.

The app uses the anon key in the browser; never put a Supabase service-role/secret key in a `VITE_` variable. Row-level security requires an active staff profile, but active staff currently share the same record permissions. Define and enforce least-privilege roles before adding more users or real member/financial data.

## Pilot boundaries

The finance screen is a simple register, not a double-entry ledger. Loan balances and savings are editable summary fields, not calculated from audited transactions. The cleaning log is not an employee attendance or payroll system. Do not use these screens as the source of truth for live accounting, member balances, payroll, or statutory reporting.

Keep the next accounting step deliberate: agree on the chart of accounts and approval roles, then add immutable journal entries with balanced debits and credits, loan repayment allocation, member share/savings transactions, and audit history. Reconcile reports against reviewed examples before importing live balances. Test backups and restores before production use.
