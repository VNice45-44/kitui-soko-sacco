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
2. Verify that project is active and that the URL/key in the app target it, then run [`supabase/schema.sql`](supabase/schema.sql) in that project's SQL Editor. The script installs role-scoped RLS, a managed FoFo operating-unit scope, cash controls, guarantor commitments, loan schedules, attendance controls, and the supporting registers.
3. Existing Auth users are added as pending staff. Promote only the known owner account for initial setup, replacing the email below:

	 ```sql
	 update public.staff_profiles
	 set role = 'owner', status = 'active', approved_at = now()
	 where lower(email) = lower('ADMIN_EMAIL')
		 and status = 'pending'
		 and not exists (
			 select 1 from public.staff_profiles
			 where role in ('owner', 'admin') and status = 'active'
		 );
	 ```

4. Staff can request access from the sign-in screen. New accounts remain pending and cannot access SACCO records until approved. During this pilot, assign a role and approve each request in the SQL Editor while signed into the correct Supabase project; do not expose role assignment to public users.
5. The available roles are Owner, General manager, Finance officer, Credit officer, Asset manager, HR / office manager, Board member (read-only), and Staff member (own attendance only). Owner/admin has full access. Credit officers prepare applications but cannot approve or disburse; a general manager/owner approves and finance/management disburses.
6. Restart the local dev server and confirm sign-in, email confirmation, pending access, and each role's access using separate test accounts.

The app uses the anon key in the browser; never put a Supabase service-role/secret key in a `VITE_` variable. Supabase row-level security is the enforcement boundary; the role-aware navigation is only the user experience layer.

## Pilot boundaries

FoFo is represented as an existing managed operating unit in Mombasa / Coast, with a provisional operating-asset register entry. No new FoFo company is formed. FoFo income/expense records post to an SACCO cash account and are append-only; register only verified transactions and establish the real account opening balances first.

Loan products carry their own guarantor-coverage ratio, maximum amount, interest method (flat, reducing balance, or none), term, and payment frequency. A guarantee is reserved against one active member's uncommitted savings; approval requires accepted cover. Disbursement is blocked if the chosen cash account cannot fund it. The database creates the repayment schedule and cash movement transactionally, allocates posted repayments to scheduled principal/interest, tracks overdue instalments without late fees, and only releases guarantees after clearance. Late fees are intentionally not implemented.

The current system is still an operations pilot, not audited accounting or a production lending core. Member savings/shares remain editable summary fields rather than an immutable deposit ledger; legacy loans/financial entries remain editable registers; no double-entry journal, bank/M-Pesa reconciliation, interest-policy approval workflow, loan-document collection, payroll/statutory deductions, asset depreciation, board minutes, arrears grace periods, late fees, or statutory SACCO reporting is included. Attendance self-service is limited to clock-in/out for an authenticated Staff member; HR/office roles maintain the staff register. Do not use demo records or unreconciled balances as the source of truth for live member funds, payroll, or statutory reporting.

Before live use, approve lending and interest policy values, opening balances, account mappings, approval limits, recovery/guarantee-call rules, privacy/access matrix, and accounting treatment. Reconcile the schedule formulas against reviewed examples, add immutable balanced journal entries and deposit/withdrawal transactions, introduce audit history and backups, and test restore and concurrency behavior with separate accounts.
