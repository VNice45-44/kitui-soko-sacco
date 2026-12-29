# Kitui Soko Sacco

An operations prototype for a community savings and credit co-operative in Kitui County, Kenya.

## Run locally

```sh
npm install
npm run dev
```

Without cloud credentials the app uses a local workspace persisted in this browser's local storage. New local workspaces start without fabricated member, employee, loan, contact, or financial examples; the FoFo managed-unit placeholder and attendance review defaults remain. Existing browser records are preserved. Create, edit, search, and CSV export are available in the operational registers.

## Supabase setup

1. Set `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` in `.env.local` locally and in the matching Vercel deployment environment. Use the URL and publishable/anon key from the same Supabase project.
2. Verify that project is active and that the URL/key in the app target it, test the migration on a non-production copy, then apply [`supabase/schema.sql`](supabase/schema.sql) in that project's SQL Editor. The script installs role-scoped RLS, a managed FoFo operating-unit scope, cash controls, guarantor commitments, loan schedules and servicing, savings history, repayment reversal approvals, attendance identity/corrections, HR-limited employee-profile linking, private role-routed internal requests, and supporting registers.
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
5. The available roles are Owner, existing Admin, General manager, Finance officer, Credit officer, Asset manager, HR / office manager, Board member (read-only), and Staff member. Owner/admin has full access. HR can view the role directory and link active accounts to active employee records, but cannot activate accounts or change their roles. Credit officers may review and approve applications; Finance/authorized management disburses. Legacy `loans` records are historical and read-only; all new loans use applications, schedules, and repayments.
6. Restart the local dev server and confirm sign-in, email confirmation, pending access, and each role's access using separate test accounts.

The app uses the anon key in the browser; never put a Supabase service-role/secret key in a `VITE_` variable. Supabase row-level security is the enforcement boundary; the role-aware navigation is only the user experience layer.

The schema in this repository is the intended target, not proof of the live project's migration state. The latest backend report said cash movement posting, loan lifecycle/servicing, and attendance enforcement still needed installation; those remain untrusted until this schema (or equivalent migrations) is applied and verified against the live project.

## Pilot boundaries

FoFo is represented as an existing managed operating unit in Mombasa / Coast, with a provisional KES 1,500,000 operating-asset valuation pending formal valuation. No new FoFo company is formed. FoFo income/expense records post to an SACCO cash account and are append-only; register only verified transactions and establish the real account opening balances first.

Loan products carry their own guarantor-coverage ratio, maximum amount, interest method (flat, reducing balance, or none), term, payment frequency, and whether future instalments may be paid early. A guarantee is reserved against one active member's uncommitted savings; approval requires accepted cover. Disbursement is blocked if the chosen cash account cannot fund it. The database creates the repayment schedule and cash movement transactionally, allocates partial repayments oldest-installment-first (interest before principal), routes repayment excess into an auditable member savings transaction, tracks overdue instalments without late fees, and only releases guarantees after clearance. Repayment references are idempotent. Finance may request a full repayment reversal; an Owner or General Manager must approve it, and the system posts compensating entries and recalculates the schedule. Reversals are blocked after guarantee release and must be requested in reverse posting order. Team requests are private to the requester, assigned role, and administrators; they are in-app only and do not send email or phone notifications. Late fees are intentionally not implemented.

Savings balances are maintained from append-only deposit, withdrawal, adjustment, opening-balance, and loan-overpayment transactions. Existing member balances are carried into the ledger as opening entries; withdrawals cannot breach accepted guarantor commitments. Attendance uses a stable employee profile ID, calculates overnight shifts using the Africa/Nairobi business timezone, and stores reasoned HR corrections in an append-only audit log. Repeated absence flags are non-punitive and configurable; the default is four recorded missed shifts in a rolling 30-day window.

The current system is still an operations pilot, not audited accounting or a production lending core. Legacy loan records remain read-only and are not automatically migrated into the new loan flow. No double-entry journal, bank/M-Pesa reconciliation, interest-policy approval workflow, loan-document collection, payroll/statutory deductions, asset depreciation, board minutes, arrears grace periods, late fees, or statutory SACCO reporting is included. Attendance self-service is limited to clock-in/out for an authenticated Staff member; HR/office roles maintain the staff register and review corrections. Do not use local workspace records or unreconciled balances as the source of truth for live member funds, payroll, or statutory reporting.

Before live use, approve lending and interest policy values, verify migrated savings opening balances, reconcile cash opening balances and account mappings, confirm approval limits and recovery/guarantee-call rules, and review privacy/access and accounting treatment. Reconcile schedule formulas against reviewed examples, add a balanced double-entry journal, complete recovery/backup procedures, and test restore and concurrency behavior with separate accounts.
