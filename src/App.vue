<script setup>
import { computed, onMounted, ref } from 'vue'
import { Activity, ArrowDownRight, ArrowUpRight, Banknote, BookUser, BriefcaseBusiness, CalendarDays, Check, ChevronDown, ChevronRight, CircleHelp, Clock3, Download, Ellipsis, HandCoins, LayoutDashboard, LogOut, Menu, Plus, Search, ShieldCheck, Sparkles, Trash2, Users, Wallet, X } from '@lucide/vue'
import { supabase, getRecords, saveRecord, deleteRecord, subscribeToAuth } from './lib/saccoStore.js'

const nav = [
  ['overview', 'Overview', LayoutDashboard], ['members', 'Members & shares', Users], ['loans', 'Loans', HandCoins],
  ['finance', 'Finance & assets', Wallet], ['employees', 'Employees', BriefcaseBusiness], ['cleaning', 'Janitor & cleaning', Sparkles],
  ['contacts', 'Address book', BookUser], ['management', 'Management', ShieldCheck],
]
const config = {
  members: { title: 'Members & shareholders', eyebrow: 'MEMBER REGISTER', table: 'members', add: 'Add member', cols: [['name', 'Member'], ['member_no', 'Member no.'], ['phone', 'Phone'], ['shares', 'Shares'], ['savings', 'Savings'], ['status', 'Status']], fields: [['name', 'Full name', 'text'], ['member_no', 'Member number', 'text'], ['phone', 'Phone number', 'tel'], ['shares', 'Shares held', 'number'], ['savings', 'Savings balance (KES)', 'number'], ['status', 'Status', 'select', ['Active', 'Pending', 'Dormant']]] },
  loans: { title: 'Credit portfolio', eyebrow: 'LENDING & DEBTORS', table: 'loans', add: 'Record loan', cols: [['borrower', 'Borrower'], ['member_no', 'Member no.'], ['loan_type', 'Product'], ['principal', 'Principal'], ['balance', 'Balance'], ['due_date', 'Due date'], ['status', 'Status']], fields: [['borrower', 'Borrower name', 'text'], ['member_no', 'Member number', 'text'], ['loan_type', 'Loan product', 'text'], ['principal', 'Principal (KES)', 'number'], ['balance', 'Balance due (KES)', 'number'], ['due_date', 'Due date', 'date'], ['status', 'Status', 'select', ['Current', 'In arrears', 'Cleared']]] },
  finance: { title: 'Finance & assets', eyebrow: 'BOOKS & POSITION', table: 'financial_entries', add: 'Add entry', cols: [['entry_type', 'Type'], ['description', 'Description'], ['category', 'Category'], ['amount', 'Amount'], ['date', 'Date'], ['counterparty', 'Counterparty']], fields: [['entry_type', 'Entry type', 'select', ['Income', 'Expense', 'Asset', 'Debtor', 'Creditor']], ['description', 'Description', 'text'], ['category', 'Category', 'text'], ['amount', 'Amount (KES)', 'number'], ['date', 'Date', 'date'], ['counterparty', 'Counterparty', 'text']] },
  employees: { title: 'Employees', eyebrow: 'PEOPLE & PAYROLL', table: 'employees', add: 'Add employee', cols: [['name', 'Employee'], ['role', 'Role'], ['department', 'Department'], ['phone', 'Phone'], ['status', 'Status']], fields: [['name', 'Full name', 'text'], ['role', 'Role', 'text'], ['department', 'Department', 'text'], ['phone', 'Phone number', 'tel'], ['status', 'Status', 'select', ['Active', 'On leave', 'Inactive']] ] },
  cleaning: { title: 'Janitor & cleaning log', eyebrow: 'FACILITIES & HOURS', table: 'cleaning_logs', add: 'Log cleaning shift', cols: [['employee', 'Team member'], ['area', 'Area'], ['hours', 'Hours'], ['date', 'Date'], ['status', 'Status']], fields: [['employee', 'Employee name', 'text'], ['area', 'Area cleaned', 'text'], ['hours', 'Hours worked', 'number'], ['date', 'Date', 'date'], ['status', 'Status', 'select', ['Complete', 'Scheduled', 'Missed']]] },
  contacts: { title: 'Organization address book', eyebrow: 'SACCO NETWORK', table: 'contacts', add: 'Add contact', cols: [['name', 'Contact'], ['organization', 'Organization'], ['category', 'Relationship'], ['phone', 'Phone'], ['email', 'Email'], ['location', 'Location']], fields: [['name', 'Contact name', 'text'], ['organization', 'Organization', 'text'], ['category', 'Relationship', 'select', ['Supplier', 'Bank', 'Co-operative', 'Government', 'Community', 'Other']], ['phone', 'Phone number', 'tel'], ['email', 'Email', 'email'], ['location', 'Location', 'text']] },
  management: { title: 'Management & governance', eyebrow: 'LEADERSHIP REGISTER', table: 'employees', add: 'Add leader', cols: [['name', 'Leader'], ['role', 'Position'], ['department', 'Committee'], ['phone', 'Phone'], ['status', 'Status']], fields: [['name', 'Full name', 'text'], ['role', 'Position', 'text'], ['department', 'Committee / board', 'text'], ['phone', 'Phone number', 'tel'], ['status', 'Status', 'select', ['Active', 'On leave', 'Inactive']]], filter: (row) => /management|board|committee/i.test(row.department || '') },
}
const section = ref('overview'), records = ref({}), loading = ref(true), query = ref(''), error = ref('')
const modal = ref(false), editing = ref(null), form = ref({}), mobileOpen = ref(false)
const session = ref(null), email = ref(''), password = ref(''), fullName = ref(''), authError = ref(''), authNotice = ref(''), authMode = ref('signin'), authBusy = ref(false), staffStatus = ref(null), staffProfile = ref(null), connectionStatus = ref(null)
const configured = Boolean(supabase)
const current = computed(() => config[section.value])
const currentNav = computed(() => nav.find(([id]) => id === section.value))
const displayName = computed(() => staffProfile.value?.full_name?.trim() || session.value?.user?.user_metadata?.full_name?.trim() || session.value?.user?.email?.split('@')[0] || 'team')
const displayInitials = computed(() => displayName.value.split(/[\s._-]+/).filter(Boolean).slice(0, 2).map((part) => part[0]).join('').toUpperCase() || 'KS')
const staffRoleLabel = computed(() => staffProfile.value?.role === 'admin' ? 'Administrator' : staffProfile.value?.role === 'staff' ? 'Staff member' : 'Local demo')
const profileDetail = computed(() => [staffProfile.value?.email || session.value?.user?.email, staffRoleLabel.value].filter(Boolean).join(' · '))
const rows = computed(() => {
  const conf = current.value
  if (!conf) return []
  let list = records.value[conf.table] || []
  if (conf.filter) list = list.filter(conf.filter)
  const needle = query.value.trim().toLowerCase()
  return needle ? list.filter((row) => Object.values(row).some((value) => String(value ?? '').toLowerCase().includes(needle))) : list
})
const members = computed(() => (records.value.members || []).filter((row) => row.status === 'Active').length)
const savings = computed(() => (records.value.members || []).reduce((sum, row) => sum + Number(row.savings || 0), 0))
const loanBook = computed(() => (records.value.loans || []).reduce((sum, row) => sum + Number(row.balance || 0), 0))
const surplus = computed(() => (records.value.financial_entries || []).reduce((sum, row) => sum + (row.entry_type === 'Income' ? Number(row.amount) : row.entry_type === 'Expense' ? -Number(row.amount) : 0), 0))
const totalFor = (type) => (records.value.financial_entries || []).filter((row) => row.entry_type === type).reduce((sum, row) => sum + Number(row.amount || 0), 0)
const assets = computed(() => totalFor('Asset')), debtors = computed(() => totalFor('Debtor')), creditors = computed(() => totalFor('Creditor'))
const cleaningHours = computed(() => (records.value.cleaning_logs || []).reduce((sum, row) => sum + Number(row.hours || 0), 0))
function money(value, short = false) {
  const amount = Number(value || 0)
  if (short && Math.abs(amount) >= 1e6) return `KES ${(amount / 1e6).toFixed(1)}m`
  if (short && Math.abs(amount) >= 1e5) return `KES ${(amount / 1e3).toFixed(0)}k`
  return `KES ${new Intl.NumberFormat('en-KE', { maximumFractionDigits: 0 }).format(amount)}`
}
function cell(key, value) {
  if (['savings', 'amount', 'principal', 'balance'].includes(key)) return money(value, true)
  if (key === 'shares') return `${Number(value || 0).toLocaleString('en-KE')} shares`
  if (key === 'hours') return `${Number(value || 0)} hrs`
  if (key === 'date' || key.endsWith('_date')) return value ? new Intl.DateTimeFormat('en-KE', { day: 'numeric', month: 'short', year: 'numeric' }).format(new Date(value)) : '—'
  return value || '—'
}
async function load() {
  loading.value = true; error.value = ''
  try {
    const tables = ['members', 'employees', 'loans', 'financial_entries', 'cleaning_logs', 'contacts']
    records.value = Object.fromEntries(await Promise.all(tables.map(async (table) => [table, await getRecords(table)])))
    if (configured) connectionStatus.value = true
  } catch (issue) { if (configured) connectionStatus.value = false; error.value = issue.message || 'Could not load records. Check the connection and database policies.' }
  finally { loading.value = false }
}
function select(id) { section.value = id; query.value = ''; mobileOpen.value = false }
function createRecord() { editing.value = null; form.value = Object.fromEntries(current.value.fields.map(([key]) => [key, key === 'date' ? new Date().toISOString().slice(0, 10) : ''])); modal.value = true }
function editRecord(row) { editing.value = row; form.value = Object.fromEntries(current.value.fields.map(([key]) => [key, row[key] ?? ''])); modal.value = true }
async function save() {
  const payload = { ...form.value }
  for (const [key, , type] of current.value.fields) if (type === 'number') payload[key] = Number(payload[key] || 0)
  try { await saveRecord(current.value.table, { ...payload, ...(editing.value ? { id: editing.value.id } : {}) }); modal.value = false; await load() }
  catch (issue) { error.value = issue.message || 'Could not save this record.' }
}
async function remove(row) {
  if (!window.confirm('Delete this record? This cannot be undone.')) return
  try { await deleteRecord(current.value.table, row.id); await load() }
  catch (issue) { error.value = issue.message || 'Could not delete this record.' }
}
async function checkStaffAccess(user) {
  authError.value = ''
  const { data, error: issue } = await supabase.from('staff_profiles').select('full_name,email,role,status').eq('user_id', user.id).maybeSingle()
  if (issue) {
    staffStatus.value = 'setup'
    staffProfile.value = null
    authError.value = issue.code === 'PGRST205' ? 'The staff access migration has not been applied to this Supabase project.' : 'Could not read your staff profile. Check the Supabase project URL, anon key, and staff_profiles policies.'
    return
  }
  if (!data) {
    staffStatus.value = 'setup'
    staffProfile.value = null
    authError.value = 'No staff profile exists for this login. Run the staff-profile backfill in Supabase, then have an administrator approve the account.'
    return
  }
  staffProfile.value = data
  staffStatus.value = data.status
  if (data.status === 'active') await load()
}
async function signIn() {
  authBusy.value = true; authError.value = ''; authNotice.value = ''
  try {
    const { data, error: issue } = await supabase.auth.signInWithPassword({ email: email.value.trim(), password: password.value })
    if (issue) throw issue
    session.value = data.session
    if (data.session) await checkStaffAccess(data.user)
  } catch (issue) { authError.value = issue.message || 'Could not sign in.' }
  finally { authBusy.value = false }
}
async function requestAccess() {
  authBusy.value = true; authError.value = ''; authNotice.value = ''
  try {
    const { data, error: issue } = await supabase.auth.signUp({
      email: email.value.trim(),
      password: password.value,
      options: { data: { full_name: fullName.value.trim() } },
    })
    if (issue) throw issue
    authNotice.value = 'Check your email to confirm your address. An administrator must approve your staff access.'
    authMode.value = 'signin'
    if (data.session) { session.value = data.session; staffStatus.value = 'pending' }
  } catch (issue) { authError.value = issue.message || 'Could not request access.' }
  finally { authBusy.value = false }
}
async function signOut() { await supabase.auth.signOut(); session.value = null; staffStatus.value = null; staffProfile.value = null }
function exportCsv() {
  const values = [current.value.cols.map(([, label]) => label), ...rows.value.map((row) => current.value.cols.map(([key]) => String(row[key] ?? '').replaceAll('"', '""')))]
  const csv = values.map((line) => line.map((value) => `"${value}"`).join(',')).join('\n')
  const link = document.createElement('a'); link.href = URL.createObjectURL(new Blob([csv], { type: 'text/csv;charset=utf-8' })); link.download = `kitui-soko-${section.value}.csv`; link.click(); URL.revokeObjectURL(link.href)
}
onMounted(async () => {
  if (supabase) {
    const { data } = await supabase.auth.getSession(); session.value = data.session
    subscribeToAuth((_session) => { session.value = _session; if (!_session) { staffStatus.value = null; staffProfile.value = null } })
    if (!session.value) { loading.value = false; return }
    await checkStaffAccess(session.value.user)
    return
  }
  await load()
})
</script>

<template>
  <main v-if="configured && (!session || staffStatus !== 'active')" class="auth-shell">
    <section class="auth-panel">
      <a class="brand-lockup" href="#"><span class="brand-mark"><Activity :size="19" /></span><span><strong>kitui soko</strong><small>SACCO OPERATIONS</small></span></a>
      <template v-if="session">
        <p class="eyebrow">STAFF ACCESS</p>
        <h1>{{ staffStatus === 'pending' ? 'Request received.' : staffStatus === 'suspended' ? 'Access paused.' : 'Workspace setup needed.' }}</h1>
        <p class="auth-copy">{{ staffStatus === 'pending' ? 'An administrator must approve your account before you can access SACCO records.' : staffStatus === 'suspended' ? 'Contact a SACCO administrator to review your access.' : 'Ask an administrator to finish the staff access setup in Supabase.' }}</p>
        <p v-if="authError" class="inline-error">{{ authError }}</p>
        <button class="button outline auth-submit" @click="signOut">Sign out</button>
      </template>
      <template v-else>
        <p class="eyebrow">SECURE STAFF ACCESS</p>
        <h1>{{ authMode === 'signup' ? 'Request access.' : 'Welcome back.' }}</h1>
        <p class="auth-copy">{{ authMode === 'signup' ? 'Create a staff account. Access begins after administrator approval.' : 'Sign in to manage your cooperative workspace.' }}</p>
        <form class="auth-form" @submit.prevent="authMode === 'signup' ? requestAccess() : signIn()">
          <label v-if="authMode === 'signup'">Full name<input v-model="fullName" type="text" autocomplete="name" required /></label>
          <label>Email address<input v-model="email" type="email" autocomplete="username" required placeholder="you@organization.co.ke" /></label>
          <label>Password<input v-model="password" type="password" :autocomplete="authMode === 'signup' ? 'new-password' : 'current-password'" :minlength="authMode === 'signup' ? 8 : undefined" required :placeholder="authMode === 'signup' ? 'At least 8 characters' : 'Enter your password'" /></label>
          <p v-if="authError" class="inline-error" role="alert">{{ authError }}</p>
          <button class="button primary auth-submit" :disabled="authBusy"><ShieldCheck :size="16" />{{ authBusy ? 'Please wait…' : authMode === 'signup' ? 'Request staff access' : 'Sign in securely' }}</button>
        </form>
        <p v-if="authNotice" class="auth-notice" role="status">{{ authNotice }}</p>
        <button class="auth-mode-toggle" type="button" @click="authMode = authMode === 'signup' ? 'signin' : 'signup'; authError = ''; authNotice = ''">{{ authMode === 'signup' ? 'Already have an account? Sign in' : 'New staff member? Request access' }}</button>
        <div class="auth-foot"><ShieldCheck :size="14" />Protected by Supabase authentication</div>
      </template>
    </section>
    <aside class="auth-side"><div><span>UKULIMA NI UTAJIRI</span><h2>Growing together,<br />one member at a time.</h2><p>Kitui County · Kenya</p></div></aside>
  </main>
  <div v-else class="app-shell">
    <aside class="sidebar" :class="{ 'sidebar-open': mobileOpen }">
      <a class="brand-lockup" href="#" @click.prevent="select('overview')"><span class="brand-mark"><Activity :size="19" /></span><span><strong>kitui soko</strong><small>SACCO OPERATIONS</small></span></a>
      <div class="workspace-switcher"><span class="workspace-avatar">KS</span><span class="workspace-name"><b>Kitui Soko Sacco</b><small>Kitui County, Kenya</small></span><ChevronDown :size="15" /></div>
      <p class="nav-caption">WORKSPACE</p>
      <nav class="main-nav" aria-label="Main navigation"><button v-for="[id, label, icon] in nav" :key="id" class="nav-item" :class="{ active: section === id }" @click="select(id)"><component :is="icon" :size="17" :stroke-width="1.8" /><span>{{ label }}</span><ChevronRight v-if="section === id" :size="14" class="nav-chevron" /></button></nav>
      <div class="sidebar-spacer"></div>
      <div class="sync-card"><span class="sync-icon"><Check :size="14" /></span><span><b>{{ !configured ? 'Demo workspace' : connectionStatus === true ? 'Supabase connected' : connectionStatus === false ? 'Supabase unavailable' : 'Checking Supabase' }}</b><small>{{ !configured ? 'Changes save on this device' : connectionStatus === true ? 'Cloud data loaded' : connectionStatus === false ? 'Check project settings' : 'Verifying access' }}</small></span></div>
      <button class="profile-button" @click="configured ? signOut() : null"><span class="profile-avatar">{{ displayInitials }}</span><span class="profile-name"><b>{{ displayName }}</b><small>{{ profileDetail }}</small></span><component :is="configured ? LogOut : Ellipsis" :size="17" /></button>
    </aside>
    <section class="main-column"><header class="topbar"><button class="icon-button mobile-menu-button" aria-label="Toggle navigation" @click="mobileOpen = !mobileOpen"><Menu :size="19" /></button><div class="breadcrumbs"><span>Kitui Soko Sacco</span><ChevronRight :size="14" /><b>{{ currentNav?.[1] || 'Overview' }}</b></div><div class="topbar-actions"><span class="local-date"><CalendarDays :size="15" />{{ new Intl.DateTimeFormat('en-KE', { weekday: 'short', day: 'numeric', month: 'short' }).format(new Date()) }}</span><button class="icon-button help-button" title="Help and support"><CircleHelp :size="17" /></button><span class="topbar-avatar">{{ displayInitials }}</span></div></header>
      <div class="page-content"><div v-if="error" class="alert-banner"><span>{{ error }}</span><button class="icon-button" aria-label="Dismiss alert" @click="error = ''"><X :size="16" /></button></div>
        <template v-if="section === 'overview'"><section class="page-heading overview-heading"><div><p class="eyebrow">{{ configured ? connectionStatus === true ? 'SUPABASE DATA' : 'CHECKING CONNECTION' : 'DEMO DATA' }} <i></i> {{ new Intl.DateTimeFormat('en-KE', { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }).format(new Date()).toUpperCase() }}</p><h1>Good morning, {{ displayName }} <span class="wave">↗</span></h1><p class="heading-description">Here’s the pulse of your cooperative today.</p></div><button class="button primary" @click="select('members')"><Plus :size="16" />Add a member</button></section>
          <section class="metric-grid"><article class="metric-card"><div class="metric-top"><span>Active members</span><span class="metric-icon coral"><Users :size="17" /></span></div><div class="metric-value">{{ members.toLocaleString('en-KE') }}</div><div class="metric-foot"><span class="trend up"><ArrowUpRight :size="14" />8.2%</span><span>vs. last quarter</span></div><div class="spark coral-bars"><i v-for="(height, index) in [12,17,15,23,18,30,25,36,31,44,38,51,45,59,52,69]" :key="index" :style="{ height: `${height}%` }"></i></div></article><article class="metric-card"><div class="metric-top"><span>Member savings</span><span class="metric-icon green"><Banknote :size="17" /></span></div><div class="metric-value metric-money">{{ money(savings, true) }}</div><div class="metric-foot"><span class="trend up"><ArrowUpRight :size="14" />5.4%</span><span>this quarter</span></div><div class="spark green-bars"><i v-for="(height, index) in [18,24,21,33,28,38,34,47,40,54,49,61,58,72,65,81]" :key="index" :style="{ height: `${height}%` }"></i></div></article><article class="metric-card"><div class="metric-top"><span>Loan book</span><span class="metric-icon blue"><HandCoins :size="17" /></span></div><div class="metric-value metric-money">{{ money(loanBook, true) }}</div><div class="metric-foot"><span class="trend down"><ArrowDownRight :size="14" />2.1%</span><span>in arrears</span></div><div class="spark blue-bars"><i v-for="(height, index) in [60,53,62,48,55,42,49,36,45,31,39,28,34,22,29,18]" :key="index" :style="{ height: `${height}%` }"></i></div></article><article class="metric-card"><div class="metric-top"><span>Net surplus · YTD</span><span class="metric-icon yellow"><Activity :size="17" /></span></div><div class="metric-value metric-money">{{ money(surplus, true) }}</div><div class="metric-foot"><span class="trend up"><ArrowUpRight :size="14" />12.6%</span><span>vs. last year</span></div><div class="spark yellow-bars"><i v-for="(height, index) in [14,19,16,29,23,31,27,38,34,46,41,58,52,66,61,77]" :key="index" :style="{ height: `${height}%` }"></i></div></article></section>
          <section class="overview-grid"><article class="surface growth-panel"><div class="surface-heading"><div><p class="eyebrow">PERFORMANCE</p><h2>Co-operative growth</h2></div><button class="select-button">This year <ChevronDown :size="14" /></button></div><div class="growth-summary"><strong>+11.6%</strong><span>membership growth</span><span class="growth-legend"><i></i>Members</span></div><div class="chart-wrap"><div class="chart-y"><span>300</span><span>200</span><span>100</span><span>0</span></div><div class="chart"><div class="chart-grid"><i></i><i></i><i></i><i></i></div><svg viewBox="0 0 640 150" preserveAspectRatio="none" role="img" aria-label="Membership increased steadily this year"><defs><linearGradient id="area" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#df6e4d" stop-opacity=".2"/><stop offset="1" stop-color="#df6e4d" stop-opacity="0"/></linearGradient></defs><path d="M0 125 C55 119 62 110 110 112 S169 101 210 96 S267 99 320 79 S378 87 420 63 S482 67 525 48 S585 43 640 18 L640 150 L0 150Z" fill="url(#area)"/><path d="M0 125 C55 119 62 110 110 112 S169 101 210 96 S267 99 320 79 S378 87 420 63 S482 67 525 48 S585 43 640 18" fill="none" stroke="#d66d4e" stroke-width="3" stroke-linecap="round"/></svg></div></div><div class="chart-x"><span>Jan</span><span>Mar</span><span>May</span><span>Jul</span><span>Sep</span><span>Nov</span></div></article><article class="surface snapshot-panel"><div class="surface-heading"><div><p class="eyebrow">BALANCE SHEET</p><h2>Financial snapshot</h2></div><button class="icon-button" title="View full records" @click="select('finance')"><Ellipsis :size="18" /></button></div><div class="snapshot-list"><div><i class="dot teal"></i><span>Assets</span><b>{{ money(assets, true) }}</b></div><div><i class="dot blue-dot"></i><span>Debtors</span><b>{{ money(debtors, true) }}</b></div><div><i class="dot coral-dot"></i><span>Creditors</span><b>{{ money(creditors, true) }}</b></div><div><i class="dot yellow-dot"></i><span>Staff</span><b>{{ (records.employees || []).filter((row) => row.status === 'Active').length }} active</b></div></div><button class="text-link" @click="select('finance')">View financial records <ChevronRight :size="14" /></button></article></section>
          <section class="surface activity-panel"><div class="surface-heading"><div><p class="eyebrow">TODAY AT A GLANCE</p><h2>Operations overview</h2></div><span class="updated-label"><i></i>{{ !configured ? 'Demo records' : connectionStatus === true ? 'Supabase records' : connectionStatus === false ? 'Connection issue' : 'Checking connection' }}</span></div><div class="ops-grid"><button @click="select('loans')"><span class="ops-icon blue-bg"><HandCoins :size="17" /></span><span><b>{{ (records.loans || []).length }} loans</b><small>{{ (records.loans || []).filter((loan) => loan.status === 'In arrears').length }} require follow-up</small></span><ChevronRight :size="16" /></button><button @click="select('cleaning')"><span class="ops-icon green-bg"><Clock3 :size="17" /></span><span><b>{{ cleaningHours }} cleaning hours</b><small>{{ (records.cleaning_logs || []).length }} shift logs recorded</small></span><ChevronRight :size="16" /></button><button @click="select('management')"><span class="ops-icon yellow-bg"><ShieldCheck :size="17" /></span><span><b>{{ (records.employees || []).filter((row) => /management|board|committee/i.test(row.department || '')).length }} leaders</b><small>Management & governance</small></span><ChevronRight :size="16" /></button></div></section>
        </template>
        <template v-else><section class="page-heading"><div><p class="eyebrow">{{ current.eyebrow }}</p><h1>{{ current.title }}</h1><p class="heading-description">{{ section === 'finance' ? 'Track income, expenditure, assets, debtors and creditors.' : section === 'cleaning' ? 'Keep facilities shifts and cleaning hours accountable.' : section === 'contacts' ? 'Keep your cooperative’s working relationships close at hand.' : 'Review and maintain Kitui Soko Sacco records.' }}</p></div><button class="button primary" @click="createRecord"><Plus :size="16" />{{ current.add }}</button></section>
          <section v-if="section === 'finance'" class="finance-mini-grid"><article><span>Assets</span><b>{{ money(assets, true) }}</b></article><article><span>Debtors</span><b>{{ money(debtors, true) }}</b></article><article><span>Creditors</span><b>{{ money(creditors, true) }}</b></article><article><span>Net surplus</span><b>{{ money(surplus, true) }}</b></article></section><section v-if="section === 'cleaning'" class="cleaning-banner"><span class="ops-icon green-bg"><Clock3 :size="18" /></span><span><b>{{ cleaningHours }} hours logged</b><small>Across {{ (records.cleaning_logs || []).length }} recorded shifts</small></span><span class="cleaning-note">Facility care, recorded</span></section>
          <section class="surface table-surface"><div class="table-toolbar"><div class="table-count"><b>{{ rows.length }}</b> {{ section === 'members' ? 'members' : section === 'loans' ? 'loans' : section === 'contacts' ? 'contacts' : 'records' }}</div><div class="table-actions"><label class="search-box"><Search :size="16" /><input v-model="query" type="search" placeholder="Search records" /></label><button class="button outline" @click="exportCsv"><Download :size="15" />Export</button></div></div><div class="table-scroll"><table><thead><tr><th v-for="[key, label] in current.cols" :key="key">{{ label }}</th><th></th></tr></thead><tbody><tr v-if="loading"><td :colspan="current.cols.length + 1" class="empty-state">Loading records…</td></tr><tr v-else-if="!rows.length"><td :colspan="current.cols.length + 1" class="empty-state">No matching records. Add one to get started.</td></tr><tr v-for="row in rows" v-else :key="row.id"><td v-for="[key] in current.cols" :key="key"><span v-if="key === 'name' || key === 'borrower'" class="table-person"><i>{{ String(row[key] || '?').split(' ').map((part) => part[0]).slice(0, 2).join('') }}</i><b>{{ cell(key, row[key]) }}</b></span><span v-else-if="key === 'status' || key === 'entry_type'" class="status-pill" :class="`status-${String(row[key]).toLowerCase().replaceAll(' ', '-')}`">{{ row[key] }}</span><template v-else>{{ cell(key, row[key]) }}</template></td><td class="row-actions"><button class="icon-button" title="Edit record" @click="editRecord(row)"><Ellipsis :size="17" /></button><button class="icon-button delete-action" title="Delete record" @click="remove(row)"><Trash2 :size="15" /></button></td></tr></tbody></table></div><footer class="table-footer"><span>Showing {{ rows.length }} records</span><span>{{ !configured ? 'Saved on this device' : connectionStatus === true ? 'Synced with Supabase' : 'Not synced' }} <Check :size="14" /></span></footer></section></template>
      </div>
    </section>
    <div v-if="modal" class="modal-backdrop" @click.self="modal = false"><section class="record-modal" role="dialog" aria-modal="true"><header class="modal-heading"><div><p class="eyebrow">{{ editing ? 'UPDATE RECORD' : 'NEW RECORD' }}</p><h2>{{ editing ? 'Edit record' : current.add }}</h2></div><button class="icon-button" aria-label="Close dialog" @click="modal = false"><X :size="18" /></button></header><form @submit.prevent="save"><label v-for="[key, label, type, options] in current.fields" :key="key">{{ label }}<select v-if="type === 'select'" v-model="form[key]" required><option value="" disabled>Select {{ label.toLowerCase() }}</option><option v-for="option in options" :key="option">{{ option }}</option></select><input v-else v-model="form[key]" :type="type" :min="type === 'number' ? 0 : undefined" :step="type === 'number' ? 'any' : undefined" required /></label><footer class="modal-actions"><button type="button" class="button outline" @click="modal = false">Cancel</button><button class="button primary"><Check :size="16" />{{ editing ? 'Save changes' : 'Create record' }}</button></footer></form></section></div>
  </div>
</template>
