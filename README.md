# Kitui Soko Sacco

An operations prototype for a community savings and credit co-operative in Kitui County, Kenya.

## Run locally

```sh
npm install
npm run dev
```

Without Supabase credentials the app opens in demo mode. Records are seeded on first launch and persisted in this browser's local storage. Create, edit, delete, search, and CSV export are available in the operational registers.

## Connect Supabase

1. Create a Supabase project and run [`supabase/schema.sql`](supabase/schema.sql) in its SQL editor.
2. Create at least one staff user in Supabase Authentication.
3. Copy `.env.example` to `.env.local` and set `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` from the project API settings.
4. Restart the Vite dev server and sign in with the staff user's credentials.

The schema enables row-level security and allows authenticated users to manage records. This prototype assumes a single SACCO workspace; before production, add organization-scoped roles and policies, audit trails, backups, and a reviewed accounting workflow. Do not use demo records as financial or member source-of-truth data.# Vue 3 + Vite

This template should help get you started developing with Vue 3 in Vite. The template uses Vue 3 `<script setup>` SFCs, check out the [script setup docs](https://v3.vuejs.org/api/sfc-script-setup.html#sfc-script-setup) to learn more.

Learn more about IDE Support for Vue in the [Vue Docs Scaling up Guide](https://vuejs.org/guide/scaling-up/tooling.html#ide-support).
