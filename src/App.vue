<script setup>
import { computed, onMounted, ref } from 'vue'
import { Activity, ArrowDownRight, ArrowUpRight, Banknote, BookUser, BriefcaseBusiness, CalendarDays, Check, ChevronDown, ChevronRight, CircleHelp, Clock3, Download, Ellipsis, HandCoins, LayoutDashboard, LogOut, Menu, Plus, Search, ShieldCheck, Sparkles, Trash2, Users, Wallet, X } from '@lucide/vue'
import { supabase, getRecords, saveRecord, deleteRecord, subscribeToAuth } from './lib/saccoStore.js'
import { buildLoanSchedule } from './lib/loanModel.js'

const nav = [
  ['overview', 'Overview', LayoutDashboard], ['members', 'Members & shares', Users], ['loans', 'Loans', HandCoins], ['loan_applications', 'Loan applications', HandCoins],
  ['loan_products', 'Loan products', HandCoins], ['guarantees', 'Guarantor book', ShieldCheck], ['installments', 'Repayment schedule', CalendarDays], ['repayments', 'Repayments', Banknote],
  ['finance', 'Finance & assets', Wallet], ['liquidity', 'Cash & liquidity', Banknote], ['cashbook', 'Cash movements', Banknote], ['asset_management', 'Managed assets', BriefcaseBusiness], ['fofo_cashflow', 'FoFo cashflow', Activity],
  ['employees', 'Employees', Users], ['attendance', 'Attendance', Clock3], ['staff_expenses', 'Office expenses', Wallet],
  ['cleaning', 'Janitor & cleaning', Sparkles], ['contacts', 'Address book', BookUser], ['management', 'Management', ShieldCheck], ['access', 'Users & roles', ShieldCheck],
]
const config = {
  members: { title: 'Members & shareholders', eyebrow: 'MEMBER REGISTER', table: 'members', add: 'Add member', cols: [['name', 'Member'], ['member_no', 'Member no.'], ['phone', 'Phone'], ['shares', 'Shares'], ['savings', 'Savings'], ['status', 'Status']], fields: [['name', 'Full name', 'text'], ['member_no', 'Member number', 'text'], ['phone', 'Phone number', 'tel'], ['shares', 'Shares held', 'number'], ['savings', 'Savings balance (KES)', 'number'], ['status', 'Status', 'select', ['Active', 'Pending', 'Dormant']]] },
  loans: { title: 'Credit portfolio', eyebrow: 'LENDING & DEBTORS', table: 'loans', add: 'Record loan', cols: [['borrower', 'Borrower'], ['member_no', 'Member no.'], ['loan_type', 'Product'], ['principal', 'Principal'], ['balance', 'Balance'], ['due_date', 'Due date'], ['status', 'Status']], fields: [['borrower', 'Borrower name', 'text'], ['member_no', 'Member number', 'text'], ['loan_type', 'Loan product', 'text'], ['principal', 'Principal (KES)', 'number'], ['balance', 'Balance due (KES)', 'number'], ['due_date', 'Due date', 'date'], ['status', 'Status', 'select', ['Current', 'In arrears', 'Cleared']]] },
  loan_applications: { title: 'Loan applications & disbursement', eyebrow: 'CREDIT WORKFLOW', table: 'loan_applications', add: 'Start loan application', cols: [['loan_reference', 'Loan reference'], ['borrower', 'Borrower'], ['member_no', 'Member no.'], ['product_name', 'Product'], ['principal', 'Requested (KES)'], ['term_months', 'Months'], ['status', 'Stage'], ['disbursed_at', 'Disbursed']], fields: [['loan_reference', 'Unique loan reference', 'text'], ['borrower', 'Borrower name', 'text'], ['member_no', 'Borrower member no.', 'text'], ['product_name', 'Loan product', 'text'], ['principal', 'Requested amount (KES)', 'number'], ['term_months', 'Repayment term (months)', 'number'], ['first_due_date', 'First repayment due date', 'date'], ['status', 'Application stage', 'select', ['Draft', 'Submitted', 'Under review', 'Approved', 'Disbursed', 'Current', 'In arrears', 'Cleared', 'Rejected']], ['cash_account', 'Disbursement cash account', 'text']] },
  finance: { title: 'Finance & assets', eyebrow: 'BOOKS & POSITION', table: 'financial_entries', add: 'Add entry', cols: [['entry_type', 'Type'], ['description', 'Description'], ['category', 'Category'], ['amount', 'Amount'], ['date', 'Date'], ['counterparty', 'Counterparty']], fields: [['entry_type', 'Entry type', 'select', ['Income', 'Expense', 'Asset', 'Debtor', 'Creditor']], ['description', 'Description', 'text'], ['category', 'Category', 'text'], ['amount', 'Amount (KES)', 'number'], ['date', 'Date', 'date'], ['counterparty', 'Counterparty', 'text']] },
  employees: { title: 'Employees', eyebrow: 'PEOPLE & PAYROLL', table: 'employees', add: 'Add employee', cols: [['name', 'Employee'], ['role', 'Role'], ['department', 'Department'], ['phone', 'Phone'], ['status', 'Status']], fields: [['name', 'Full name', 'text'], ['role', 'Role', 'text'], ['department', 'Department', 'text'], ['phone', 'Phone number', 'tel'], ['status', 'Status', 'select', ['Active', 'On leave', 'Inactive']] ] },
  cleaning: { title: 'Janitor & cleaning log', eyebrow: 'FACILITIES & HOURS', table: 'cleaning_logs', add: 'Log cleaning shift', cols: [['employee', 'Team member'], ['area', 'Area'], ['hours', 'Hours'], ['date', 'Date'], ['status', 'Status']], fields: [['employee', 'Employee name', 'text'], ['area', 'Area cleaned', 'text'], ['hours', 'Hours worked', 'number'], ['date', 'Date', 'date'], ['status', 'Status', 'select', ['Complete', 'Scheduled', 'Missed']]] },
  contacts: { title: 'Organization address book', eyebrow: 'SACCO NETWORK', table: 'contacts', add: 'Add contact', cols: [['name', 'Contact'], ['organization', 'Organization'], ['category', 'Relationship'], ['phone', 'Phone'], ['email', 'Email'], ['location', 'Location']], fields: [['name', 'Contact name', 'text'], ['organization', 'Organization', 'text'], ['category', 'Relationship', 'select', ['Supplier', 'Bank', 'Co-operative', 'Government', 'Community', 'Other']], ['phone', 'Phone number', 'tel'], ['email', 'Email', 'email'], ['location', 'Location', 'text']] },
  management: { title: 'Management & governance', eyebrow: 'LEADERSHIP REGISTER', table: 'employees', add: 'Add leader', cols: [['name', 'Leader'], ['role', 'Position'], ['department', 'Committee'], ['phone', 'Phone'], ['status', 'Status']], fields: [['name', 'Full name', 'text'], ['role', 'Position', 'text'], ['department', 'Committee / board', 'text'], ['phone', 'Phone number', 'tel'], ['status', 'Status', 'select', ['Active', 'On leave', 'Inactive']]], filter: (row) => /management|board|committee/i.test(row.department || '') },
  loan_products: { title: 'Loan products & policy', eyebrow: 'CREDIT SETTINGS', table: 'loan_products', add: 'Add loan product', cols: [['name', 'Product'], ['guarantor_coverage_ratio', 'Guarantee cover'], ['interest_method', 'Interest method'], ['repayment_frequency', 'Frequency'], ['max_amount', 'Maximum principal'], ['interest_rate', 'Annual interest rate'], ['term_months', 'Term (months)'], ['status', 'Status']], fields: [['name', 'Product name', 'text'], ['guarantor_coverage_ratio', 'Required guarantor cover (e.g. 1 = 100%)', 'number'], ['max_amount', 'Maximum principal (KES)', 'number'], ['interest_rate', 'Annual interest rate (%)', 'number'], ['interest_method', 'Interest method', 'select', ['flat', 'reducing_balance', 'none']], ['repayment_frequency', 'Repayment frequency', 'select', ['monthly', 'fortnightly', 'weekly']], ['term_months', 'Maximum term (months)', 'number'], ['status', 'Status', 'select', ['Active', 'Inactive']] ] },
  installments: { title: 'Repayment schedule', eyebrow: 'DUE DATES & COLLECTION STATUS', table: 'loan_installments', add: '', cols: [['loan_reference', 'Loan reference'], ['installment_no', 'Installment'], ['due_date', 'Due date'], ['principal_due', 'Principal due'], ['interest_due', 'Interest due'], ['principal_paid', 'Principal paid'], ['interest_paid', 'Interest paid'], ['status', 'Status']] },
  fofo_cashflow: { title: 'FoFo operating cashflow', eyebrow: 'EXISTING OPERATION · MOMBASA / COAST', table: 'unit_cashflows', add: 'Record FoFo cashflow', cols: [['flow_type', 'Flow'], ['category', 'Category'], ['description', 'Description'], ['amount', 'Amount'], ['account_name', 'Cash account'], ['date', 'Date'], ['reference', 'Reference']], fields: [['flow_type', 'Cashflow type', 'select', ['Income', 'Expense']], ['category', 'Category', 'text'], ['description', 'Description', 'text'], ['amount', 'Amount (KES)', 'number'], ['account_name', 'Receiving / paying cash account', 'text'], ['date', 'Date', 'date'], ['reference', 'Receipt / transaction reference', 'text']] },
  guarantees: { title: 'Guarantor commitments', eyebrow: 'MEMBER EXPOSURE', table: 'guarantees', add: 'Record guarantee', cols: [['loan_reference', 'Loan'], ['guarantor', 'Guarantor'], ['member_no', 'Member no.'], ['amount', 'Pledged amount'], ['status', 'Status']], fields: [['loan_reference', 'Loan reference', 'text'], ['borrower_member_no', 'Borrower member no.', 'text'], ['guarantor', 'Guarantor name', 'text'], ['member_no', 'Guarantor member no.', 'text'], ['amount', 'Pledged amount (KES)', 'number'], ['status', 'Status', 'select', ['Pending', 'Accepted', 'Released', 'Called', 'Rejected']] ] },
  repayments: { title: 'Loan repayments', eyebrow: 'COLLECTIONS & ALLOCATION', table: 'loan_repayments', add: 'Record repayment', cols: [['loan_reference', 'Loan reference'], ['borrower', 'Borrower'], ['amount', 'Amount'], ['principal_paid', 'Principal'], ['interest_paid', 'Interest'], ['date', 'Received'], ['reference', 'Receipt / reference']], fields: [['loan_reference', 'Loan reference', 'text'], ['borrower', 'Borrower', 'text'], ['amount', 'Total received (KES)', 'number'], ['principal_paid', 'Principal allocation (KES)', 'number'], ['interest_paid', 'Interest allocation (KES)', 'number'], ['date', 'Date received', 'date'], ['reference', 'Receipt / transaction reference', 'text']] },
  asset_management: { title: 'Managed assets & operations', eyebrow: 'ASSET REGISTER', table: 'assets', add: 'Register asset', cols: [['name', 'Asset / operation'], ['asset_type', 'Type'], ['managed_unit', 'Operating unit'], ['location', 'Location'], ['purchase_cost', 'Cost (KES)'], ['current_value', 'Book value (KES)'], ['status', 'Status']], fields: [['name', 'Asset / operating unit', 'text'], ['asset_type', 'Asset type', 'text'], ['managed_unit', 'Managed operation', 'text'], ['location', 'Location', 'text'], ['purchase_cost', 'Purchase cost (KES)', 'number'], ['current_value', 'Current book value (KES)', 'number'], ['status', 'Status', 'select', ['Active', 'Under valuation', 'Disposed']] ] },
  liquidity: { title: 'Cash accounts & liquidity', eyebrow: 'CASH CONTROL', table: 'cash_accounts', add: 'Add cash account', cols: [['name', 'Account'], ['account_type', 'Type'], ['opening_balance', 'Opening cash'], ['status', 'Status']], fields: [['name', 'Account name', 'text'], ['account_type', 'Account type', 'text'], ['opening_balance', 'Verified opening balance (KES)', 'number'], ['status', 'Status', 'select', ['Active', 'Inactive']] ] },
  cashbook: { title: 'Cash movements', eyebrow: 'APPEND-ONLY CASHBOOK', table: 'cash_movements', add: 'Record cash movement', cols: [['date', 'Date'], ['account_name', 'Account'], ['direction', 'Direction'], ['category', 'Category'], ['description', 'Description'], ['amount', 'Amount'], ['reference', 'Reference']], fields: [['date', 'Movement date', 'date'], ['account_name', 'Account name', 'text'], ['direction', 'Direction', 'select', ['In', 'Out']], ['category', 'Category', 'text'], ['description', 'Description', 'text'], ['amount', 'Amount (KES)', 'number'], ['reference', 'Receipt / transaction reference', 'text']] },
  attendance: { title: 'Employee attendance', eyebrow: 'PEOPLE & TIME', table: 'attendance', add: 'Clock attendance', cols: [['employee', 'Employee'], ['work_date', 'Date'], ['clock_in', 'Clock in'], ['clock_out', 'Clock out'], ['hours', 'Hours'], ['status', 'Status']], fields: [['employee', 'Employee', 'text'], ['work_date', 'Work date', 'date'], ['clock_in', 'Clock in', 'time'], ['clock_out', 'Clock out', 'time'], ['hours', 'Hours worked', 'number'], ['status', 'Status', 'select', ['Present', 'Late', 'Absent', 'Leave']] ] },
  staff_expenses: { title: 'Office & staff expenses', eyebrow: 'OPERATING COSTS', table: 'staff_expenses', add: 'Record office expense', cols: [['employee', 'Employee'], ['category', 'Expense category'], ['description', 'Description'], ['amount', 'Amount'], ['date', 'Date'], ['receipt_ref', 'Receipt']], fields: [['employee', 'Employee / claimant', 'text'], ['category', 'Expense category', 'text'], ['description', 'Description', 'text'], ['amount', 'Amount (KES)', 'number'], ['date', 'Date', 'date'], ['receipt_ref', 'Receipt / reference', 'text']] },
  access: { title: 'Users & role access', eyebrow: 'LEAST-PRIVILEGE ACCESS', table: 'staff_profiles', add: '', cols: [['full_name', 'Staff member'], ['email', 'Email'], ['role', 'Role'], ['status', 'Access status']], fields: [['role', 'Assigned role', 'select', ['owner', 'general_manager', 'finance_officer', 'credit_officer', 'asset_manager', 'hr_officer', 'board_member', 'staff']], ['status', 'Access status', 'select', ['pending', 'active', 'suspended']]] },
}
const section = ref('overview'), records = ref({}), loading = ref(true), query = ref(''), error = ref('')
const modal = ref(false), editing = ref(null), form = ref({}), mobileOpen = ref(false)
const session = ref(null), email = ref(''), password = ref(''), fullName = ref(''), authError = ref(''), authNotice = ref(''), authMode = ref('signin'), authBusy = ref(false), staffStatus = ref(null), staffProfile = ref(null), connectionStatus = ref(null)
const configured = Boolean(supabase)
const current = computed(() => config[section.value])
const currentNav = computed(() => nav.find(([id]) => id === section.value))
const role = computed(() => configured ? staffProfile.value?.role || 'staff' : 'owner')
const roleLabels = { owner: 'Owner', admin: 'Owner / administrator', general_manager: 'General manager', finance_officer: 'Finance officer', credit_officer: 'Credit officer', asset_manager: 'Asset manager', hr_officer: 'HR / office manager', board_member: 'Board member', staff: 'Staff member' }
const roleSections = {
  owner: nav.map(([id]) => id), admin: nav.map(([id]) => id),
  general_manager: ['overview', 'members', 'loans', 'loan_applications', 'loan_products', 'guarantees', 'installments', 'repayments', 'finance', 'liquidity', 'cashbook', 'asset_management', 'fofo_cashflow', 'employees', 'attendance', 'staff_expenses', 'cleaning', 'contacts', 'management'],
  finance_officer: ['overview', 'loans', 'loan_applications', 'loan_products', 'guarantees', 'installments', 'repayments', 'finance', 'liquidity', 'cashbook', 'asset_management', 'fofo_cashflow', 'staff_expenses'],
  credit_officer: ['overview', 'members', 'loans', 'loan_applications', 'loan_products', 'guarantees', 'installments', 'repayments'],
  asset_manager: ['overview', 'asset_management', 'fofo_cashflow', 'finance'],
  hr_officer: ['overview', 'employees', 'attendance', 'staff_expenses', 'cleaning'],
  board_member: ['overview', 'members', 'loans', 'finance', 'asset_management', 'fofo_cashflow', 'management'],
  staff: ['overview', 'attendance'],
}
const visibleNav = computed(() => nav.filter(([id]) => (roleSections[role.value] || roleSections.staff).includes(id)))
function canRead(area) { return (roleSections[role.value] || roleSections.staff).includes(area) }
const writableSections = {
  owner: nav.map(([id]) => id), admin: nav.map(([id]) => id),
  general_manager: ['members', 'loans', 'loan_applications', 'loan_products', 'guarantees', 'repayments', 'finance', 'liquidity', 'cashbook', 'asset_management', 'fofo_cashflow', 'employees', 'attendance', 'staff_expenses', 'cleaning', 'contacts', 'management'],
  finance_officer: ['loan_applications', 'finance', 'liquidity', 'cashbook', 'repayments', 'staff_expenses'],
  credit_officer: ['loan_applications', 'loan_products', 'guarantees', 'repayments'],
  asset_manager: ['asset_management', 'fofo_cashflow'],
  hr_officer: ['employees', 'attendance', 'staff_expenses', 'cleaning'],
  board_member: [], staff: ['attendance'],
}
const canWrite = computed(() => (writableSections[role.value] || []).includes(section.value))
const canCreate = computed(() => canWrite.value && !(role.value === 'finance_officer' && section.value === 'loan_applications'))
const displayName = computed(() => staffProfile.value?.full_name?.trim() || session.value?.user?.user_metadata?.full_name?.trim() || session.value?.user?.email?.split('@')[0] || 'team')
const displayInitials = computed(() => displayName.value.split(/[\s._-]+/).filter(Boolean).slice(0, 2).map((part) => part[0]).join('').toUpperCase() || 'KS')
const staffRoleLabel = computed(() => configured ? roleLabels[role.value] || 'Staff member' : 'Local demo · Owner access')
const profileDetail = computed(() => [staffProfile.value?.email || session.value?.user?.email, staffRoleLabel.value].filter(Boolean).join(' · '))
const rows = computed(() => {
  const conf = current.value
  if (!conf) return []
  let list = records.value[conf.table] || []
  if (conf.filter) list = list.filter(conf.filter)
  const today = new Date().toISOString().slice(0, 10)
  if (section.value === 'installments') {
    list = list.map((row) => ({ ...row, status: row.status !== 'Paid' && row.due_date < today ? 'Overdue' : row.status }))
  }
  if (section.value === 'loan_applications') {
    list = list.map((row) => ({ ...row, status: servicingStatus(row) }))
  }
  const needle = query.value.trim().toLowerCase()
  return needle ? list.filter((row) => Object.values(row).some((value) => String(value ?? '').toLowerCase().includes(needle))) : list
})
const members = computed(() => (records.value.members || []).filter((row) => row.status === 'Active').length)
const savings = computed(() => (records.value.members || []).reduce((sum, row) => sum + Number(row.savings || 0), 0))
const loanBook = computed(() => (records.value.loans || []).reduce((sum, row) => sum + Number(row.balance || 0), 0) + (records.value.loan_installments || []).reduce((sum, row) => sum + Math.max(0, Number(row.principal_due || 0) - Number(row.principal_paid || 0)), 0))
const fofoIncome = computed(() => (records.value.unit_cashflows || []).filter((row) => row.flow_type === 'Income').reduce((sum, row) => sum + Number(row.amount || 0), 0))
const fofoExpenses = computed(() => (records.value.unit_cashflows || []).filter((row) => row.flow_type === 'Expense').reduce((sum, row) => sum + Number(row.amount || 0), 0))
const fofoNet = computed(() => fofoIncome.value - fofoExpenses.value)
const activeGuarantees = computed(() => (records.value.guarantees || []).filter((row) => ['Accepted', 'Called'].includes(row.status)))
const guaranteedExposure = computed(() => activeGuarantees.value.reduce((sum, row) => sum + Number(row.amount || 0), 0))
const guaranteeCapacity = computed(() => (records.value.members || []).filter((member) => member.status === 'Active').reduce((sum, member) => sum + Math.max(0, Number(member.savings || 0) - activeGuarantees.value.filter((row) => row.member_no === member.member_no).reduce((pledged, row) => pledged + Number(row.amount || 0), 0)), 0))
const availableCash = computed(() => (records.value.cash_accounts || []).filter((account) => account.status === 'Active').reduce((sum, account) => {
  const movements = (records.value.cash_movements || []).filter((movement) => movement.account_name === account.name)
  return sum + Number(account.opening_balance || 0) + movements.reduce((balance, movement) => balance + (movement.direction === 'In' ? 1 : -1) * Number(movement.amount || 0), 0)
}, 0))
function cashBalance(accountName) {
  const account = (records.value.cash_accounts || []).find((item) => item.name === accountName && item.status === 'Active')
  if (!account) return 0
  const movements = (records.value.cash_movements || []).filter((item) => item.account_name === accountName)
  return Number(account.opening_balance || 0) + movements.reduce((sum, item) => sum + (item.direction === 'In' ? 1 : -1) * Number(item.amount || 0), 0)
}
function fieldOptions(key, options) {
  if (section.value !== 'loan_applications' || key !== 'status') return options
  if (role.value === 'finance_officer') return editing.value?.status === 'Approved' ? ['Disbursed'] : []
  if (role.value === 'credit_officer') return options.filter((item) => ['Draft', 'Submitted', 'Under review', 'Rejected'].includes(item))
  return options
}
function canEditRow(row) {
  if (!canWrite.value) return false
  if (['cashbook', 'repayments', 'installments', 'fofo_cashflow'].includes(section.value)) return false
  if (role.value === 'staff' && section.value === 'attendance') return !row.clock_out
  if (section.value === 'loan_applications' && role.value === 'finance_officer') return row.status === 'Approved'
  if (section.value === 'loan_applications' && role.value === 'credit_officer') return !['Approved', 'Disbursed', 'Current', 'In arrears', 'Cleared'].includes(row.status)
  return true
}
function canDeleteRow(row) {
  if (!canWrite.value || ['access', 'cashbook', 'repayments', 'installments', 'fofo_cashflow'].includes(section.value)) return false
  if (role.value === 'staff') return false
  if (section.value === 'guarantees' && ['Accepted', 'Called'].includes(row.status)) {
    return (records.value.loan_applications || []).find((application) => application.loan_reference === row.loan_reference)?.status === 'Cleared'
  }
  return true
}
function servicingStatus(application) {
  if (!['Disbursed', 'Current', 'In arrears', 'Cleared'].includes(application.status)) return application.status
  const installments = (records.value.loan_installments || []).filter((row) => row.loan_reference === application.loan_reference)
  if (!installments.length) return application.status
  const unpaid = installments.filter((row) => Number(row.principal_paid) < Number(row.principal_due) || Number(row.interest_paid) < Number(row.interest_due))
  if (!unpaid.length) return 'Cleared'
  return unpaid.some((row) => row.due_date < new Date().toISOString().slice(0, 10)) ? 'In arrears' : 'Current'
}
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
  if (['savings', 'amount', 'principal', 'balance', 'purchase_cost', 'current_value', 'opening_balance', 'principal_due', 'interest_due', 'principal_paid', 'interest_paid'].includes(key)) return money(value, true)
  if (key === 'guarantor_coverage_ratio') return `${(Number(value || 0) * 100).toLocaleString('en-KE')}%`
  if (key === 'interest_rate') return `${Number(value || 0).toLocaleString('en-KE')}% p.a.`
  if (key === 'role') return roleLabels[value] || value
  if (key === 'interest_method') return value === 'reducing_balance' ? 'Reducing balance' : value === 'flat' ? 'Flat rate' : value === 'none' ? 'No interest' : value
  if (key === 'repayment_frequency') return value ? value[0].toUpperCase() + value.slice(1) : '—'
  if (key === 'shares') return `${Number(value || 0).toLocaleString('en-KE')} shares`
  if (key === 'installment_no') return `#${value}`
  if (key === 'hours') return `${Number(value || 0)} hrs`
  if (key === 'date' || key.endsWith('_date') || key === 'disbursed_at') return value ? new Intl.DateTimeFormat('en-KE', { day: 'numeric', month: 'short', year: 'numeric' }).format(new Date(value)) : '—'
  return value || '—'
}
async function load() {
  loading.value = true; error.value = ''
  try {
    const tablesByRole = {
      owner: ['members', 'employees', 'loans', 'financial_entries', 'cleaning_logs', 'contacts', 'managed_units', 'assets', 'unit_cashflows', 'loan_products', 'loan_applications', 'guarantees', 'loan_installments', 'loan_repayments', 'cash_accounts', 'cash_movements', 'attendance', 'staff_expenses'],
      admin: ['members', 'employees', 'loans', 'financial_entries', 'cleaning_logs', 'contacts', 'managed_units', 'assets', 'unit_cashflows', 'loan_products', 'loan_applications', 'guarantees', 'loan_installments', 'loan_repayments', 'cash_accounts', 'cash_movements', 'attendance', 'staff_expenses'],
      general_manager: ['members', 'employees', 'loans', 'financial_entries', 'cleaning_logs', 'contacts', 'managed_units', 'assets', 'unit_cashflows', 'loan_products', 'loan_applications', 'guarantees', 'loan_installments', 'loan_repayments', 'cash_accounts', 'cash_movements', 'attendance', 'staff_expenses'],
      finance_officer: ['members', 'loans', 'loan_products', 'loan_applications', 'guarantees', 'loan_installments', 'loan_repayments', 'financial_entries', 'managed_units', 'assets', 'unit_cashflows', 'cash_accounts', 'cash_movements', 'staff_expenses'],
      credit_officer: ['members', 'loans', 'loan_products', 'loan_applications', 'guarantees', 'loan_installments', 'loan_repayments', 'cash_accounts', 'cash_movements'],
      asset_manager: ['financial_entries', 'managed_units', 'assets', 'unit_cashflows'],
      hr_officer: ['employees', 'cleaning_logs', 'attendance', 'staff_expenses'],
      board_member: ['members', 'employees', 'loans', 'financial_entries', 'contacts', 'managed_units', 'assets', 'unit_cashflows'],
      staff: ['attendance'],
    }
    const tables = tablesByRole[role.value] || tablesByRole.staff
    records.value = Object.fromEntries(await Promise.all(tables.map(async (table) => [table, await getRecords(table)])))
    if (!configured || ['owner', 'admin'].includes(role.value)) records.value.staff_profiles = await getRecords('staff_profiles')
    if (configured) connectionStatus.value = true
  } catch (issue) { if (configured) connectionStatus.value = false; error.value = issue.message || 'Could not load records. Check the connection and database policies.' }
  finally { loading.value = false }
}
function select(id) {
  if (!(roleSections[role.value] || roleSections.staff).includes(id)) { error.value = 'Your assigned role does not have access to that workspace.'; return }
  section.value = id; query.value = ''; mobileOpen.value = false
}
function createRecord() {
  editing.value = null
  const now = new Date()
  form.value = Object.fromEntries(current.value.fields.map(([key, , type]) => [key, type === 'date' ? now.toISOString().slice(0, 10) : type === 'time' ? key === 'clock_out' ? '' : now.toTimeString().slice(0, 5) : key === 'employee' ? displayName.value : key === 'hours' ? 0 : '']))
  modal.value = true
}
function editRecord(row) {
  editing.value = row
  form.value = Object.fromEntries(current.value.fields.map(([key, , type]) => [key, type === 'time' && row[key] ? String(row[key]).slice(0, 5) : row[key] ?? '']))
  modal.value = true
}
function fieldRequired(key) { return !(section.value === 'attendance' && key === 'clock_out' && !editing.value) }
async function save() {
  const payload = { ...form.value }
  for (const [key, , type] of current.value.fields) if (type === 'number') payload[key] = Number(payload[key] || 0)
  if (section.value === 'loan_products' && (payload.guarantor_coverage_ratio <= 0 || payload.max_amount <= 0 || payload.term_months <= 0 || payload.interest_rate < 0 || (payload.interest_method === 'none' && payload.interest_rate !== 0))) { error.value = 'Set positive coverage, principal and term; no-interest products must have a 0% rate.'; return }
  if (section.value === 'guarantees') {
    const guarantor = (records.value.members || []).find((member) => member.member_no === payload.member_no)
    if (!guarantor) { error.value = 'A registered member must be selected as guarantor.'; return }
    if (payload.guarantor.trim().toLowerCase() !== guarantor.name.trim().toLowerCase()) { error.value = 'Guarantor name must match the registered member number.'; return }
    const loan = (records.value.loan_applications || []).find((item) => item.loan_reference === payload.loan_reference)
    if (!loan || loan.member_no !== payload.borrower_member_no) { error.value = 'Choose an existing application and confirm its borrower member number.'; return }
    if (payload.member_no === payload.borrower_member_no) { error.value = 'A borrower cannot guarantee their own loan.'; return }
    if (payload.amount <= 0) { error.value = 'Guarantee amount must be greater than zero.'; return }
    const existing = activeGuarantees.value.filter((row) => row.member_no === payload.member_no && row.id !== editing.value?.id).reduce((sum, row) => sum + Number(row.amount || 0), 0)
    if (payload.amount > Math.max(0, Number(guarantor.savings || 0) - existing)) { error.value = 'This guarantee exceeds the member’s uncommitted savings.'; return }
  }
  if (section.value === 'loan_applications') {
    const borrower = (records.value.members || []).find((member) => member.member_no === payload.member_no && member.status === 'Active')
    if (!borrower) { error.value = 'Loan applications require an active SACCO member.'; return }
    if (payload.borrower.trim().toLowerCase() !== borrower.name.trim().toLowerCase()) { error.value = 'Borrower name must match the registered member number.'; return }
    if (payload.principal <= 0 || payload.term_months <= 0) { error.value = 'Requested principal and repayment term must be greater than zero.'; return }
    const product = (records.value.loan_products || []).find((row) => row.name === payload.product_name && row.status === 'Active')
    if (!product) { error.value = 'Choose an active loan product with configured terms.'; return }
    if (Number(payload.principal) > Number(product.max_amount) || Number(payload.term_months) > Number(product.term_months)) { error.value = 'Requested principal or term exceeds this loan product’s configured limit.'; return }
  }
  if (section.value === 'loan_applications' && ['Approved', 'Disbursed'].includes(payload.status)) {
    const product = (records.value.loan_products || []).find((row) => row.name === payload.product_name && row.status === 'Active')
    const requiredCover = Number(payload.principal) * Number(product.guarantor_coverage_ratio)
    const secured = activeGuarantees.value.filter((row) => row.loan_reference === payload.loan_reference).reduce((sum, row) => sum + Number(row.amount || 0), 0)
    if (secured < requiredCover) { error.value = `Insufficient accepted guarantees: ${money(secured)} secured; ${money(requiredCover)} required.`; return }
  }
  if (section.value === 'loan_applications' && payload.status === 'Disbursed') {
    const balance = cashBalance(payload.cash_account)
    if (Number(payload.principal) > balance) { error.value = `Insufficient cash in ${payload.cash_account || 'the selected account'}: ${money(balance)} available for a ${money(payload.principal)} disbursement.`; return }
  }
  if (section.value === 'loan_repayments') {
    const loan = (records.value.loan_applications || []).find((item) => item.loan_reference === payload.loan_reference)
    if (!loan || payload.borrower.trim().toLowerCase() !== loan.borrower.trim().toLowerCase()) { error.value = 'Repayment must reference a loan and the matching borrower.'; return }
    if (Number(payload.amount) !== Number(payload.principal_paid) + Number(payload.interest_paid)) { error.value = 'Repayment amount must equal principal plus interest allocated.'; return }
  }
  if (section.value === 'fofo_cashflow') payload.managed_unit = 'FoFo'
  const identity = editing.value ? (editing.value.user_id ? { user_id: editing.value.user_id } : { id: editing.value.id }) : {}
  try { await saveRecord(current.value.table, { ...payload, ...identity }); modal.value = false; await load() }
  catch (issue) { error.value = issue.message || 'Could not save this record.' }
}
async function remove(row) {
  if (!window.confirm('Delete this record? This cannot be undone.')) return
  try { await deleteRecord(current.value.table, row.id || row.user_id); await load() }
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
      <nav class="main-nav" aria-label="Main navigation"><button v-for="[id, label, icon] in visibleNav" :key="id" class="nav-item" :class="{ active: section === id }" @click="select(id)"><component :is="icon" :size="17" :stroke-width="1.8" /><span>{{ label }}</span><ChevronRight v-if="section === id" :size="14" class="nav-chevron" /></button></nav>
      <div class="sidebar-spacer"></div>
      <div class="sync-card"><span class="sync-icon"><Check :size="14" /></span><span><b>{{ !configured ? 'Demo workspace' : connectionStatus === true ? 'Supabase connected' : connectionStatus === false ? 'Supabase unavailable' : 'Checking Supabase' }}</b><small>{{ !configured ? 'Changes save on this device' : connectionStatus === true ? 'Cloud data loaded' : connectionStatus === false ? 'Check project settings' : 'Verifying access' }}</small></span></div>
      <button class="profile-button" @click="configured ? signOut() : null"><span class="profile-avatar">{{ displayInitials }}</span><span class="profile-name"><b>{{ displayName }}</b><small>{{ profileDetail }}</small></span><component :is="configured ? LogOut : Ellipsis" :size="17" /></button>
    </aside>
    <section class="main-column"><header class="topbar"><button class="icon-button mobile-menu-button" aria-label="Toggle navigation" @click="mobileOpen = !mobileOpen"><Menu :size="19" /></button><div class="breadcrumbs"><span>Kitui Soko Sacco</span><ChevronRight :size="14" /><b>{{ currentNav?.[1] || 'Overview' }}</b></div><div class="topbar-actions"><span class="local-date"><CalendarDays :size="15" />{{ new Intl.DateTimeFormat('en-KE', { weekday: 'short', day: 'numeric', month: 'short' }).format(new Date()) }}</span><button class="icon-button help-button" title="Help and support"><CircleHelp :size="17" /></button><span class="topbar-avatar">{{ displayInitials }}</span></div></header>
      <div class="page-content"><div v-if="error" class="alert-banner"><span>{{ error }}</span><button class="icon-button" aria-label="Dismiss alert" @click="error = ''"><X :size="16" /></button></div>
        <template v-if="section === 'overview'"><section class="page-heading overview-heading"><div><p class="eyebrow">{{ configured ? connectionStatus === true ? 'SUPABASE DATA' : 'CHECKING CONNECTION' : 'DEMO DATA' }} <i></i> {{ new Intl.DateTimeFormat('en-KE', { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }).format(new Date()).toUpperCase() }}</p><h1>Good morning, {{ displayName }} <span class="wave">↗</span></h1><p class="heading-description">Here’s the pulse of your cooperative today.</p></div><button v-if="canWrite && canRead('members')" class="button primary" @click="select('members')"><Plus :size="16" />Add a member</button></section>
          <section class="metric-grid"><article class="metric-card"><div class="metric-top"><span>Active members</span><span class="metric-icon coral"><Users :size="17" /></span></div><div class="metric-value">{{ members.toLocaleString('en-KE') }}</div><div class="metric-foot"><span class="trend up"><ArrowUpRight :size="14" />8.2%</span><span>vs. last quarter</span></div><div class="spark coral-bars"><i v-for="(height, index) in [12,17,15,23,18,30,25,36,31,44,38,51,45,59,52,69]" :key="index" :style="{ height: `${height}%` }"></i></div></article><article class="metric-card"><div class="metric-top"><span>Member savings</span><span class="metric-icon green"><Banknote :size="17" /></span></div><div class="metric-value metric-money">{{ money(savings, true) }}</div><div class="metric-foot"><span class="trend up"><ArrowUpRight :size="14" />5.4%</span><span>this quarter</span></div><div class="spark green-bars"><i v-for="(height, index) in [18,24,21,33,28,38,34,47,40,54,49,61,58,72,65,81]" :key="index" :style="{ height: `${height}%` }"></i></div></article><article class="metric-card"><div class="metric-top"><span>Loan book</span><span class="metric-icon blue"><HandCoins :size="17" /></span></div><div class="metric-value metric-money">{{ money(loanBook, true) }}</div><div class="metric-foot"><span class="trend down"><ArrowDownRight :size="14" />2.1%</span><span>in arrears</span></div><div class="spark blue-bars"><i v-for="(height, index) in [60,53,62,48,55,42,49,36,45,31,39,28,34,22,29,18]" :key="index" :style="{ height: `${height}%` }"></i></div></article><article class="metric-card"><div class="metric-top"><span>Net surplus · YTD</span><span class="metric-icon yellow"><Activity :size="17" /></span></div><div class="metric-value metric-money">{{ money(surplus, true) }}</div><div class="metric-foot"><span class="trend up"><ArrowUpRight :size="14" />12.6%</span><span>vs. last year</span></div><div class="spark yellow-bars"><i v-for="(height, index) in [14,19,16,29,23,31,27,38,34,46,41,58,52,66,61,77]" :key="index" :style="{ height: `${height}%` }"></i></div></article></section>
          <section class="overview-grid"><article class="surface growth-panel"><div class="surface-heading"><div><p class="eyebrow">PERFORMANCE</p><h2>Co-operative growth</h2></div><button class="select-button">This year <ChevronDown :size="14" /></button></div><div class="growth-summary"><strong>+11.6%</strong><span>membership growth</span><span class="growth-legend"><i></i>Members</span></div><div class="chart-wrap"><div class="chart-y"><span>300</span><span>200</span><span>100</span><span>0</span></div><div class="chart"><div class="chart-grid"><i></i><i></i><i></i><i></i></div><svg viewBox="0 0 640 150" preserveAspectRatio="none" role="img" aria-label="Membership increased steadily this year"><defs><linearGradient id="area" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#df6e4d" stop-opacity=".2"/><stop offset="1" stop-color="#df6e4d" stop-opacity="0"/></linearGradient></defs><path d="M0 125 C55 119 62 110 110 112 S169 101 210 96 S267 99 320 79 S378 87 420 63 S482 67 525 48 S585 43 640 18 L640 150 L0 150Z" fill="url(#area)"/><path d="M0 125 C55 119 62 110 110 112 S169 101 210 96 S267 99 320 79 S378 87 420 63 S482 67 525 48 S585 43 640 18" fill="none" stroke="#d66d4e" stroke-width="3" stroke-linecap="round"/></svg></div></div><div class="chart-x"><span>Jan</span><span>Mar</span><span>May</span><span>Jul</span><span>Sep</span><span>Nov</span></div></article><article class="surface snapshot-panel"><div class="surface-heading"><div><p class="eyebrow">BALANCE SHEET</p><h2>Financial snapshot</h2></div><button class="icon-button" title="View full records" @click="select('finance')"><Ellipsis :size="18" /></button></div><div class="snapshot-list"><div><i class="dot teal"></i><span>Assets</span><b>{{ money(assets, true) }}</b></div><div><i class="dot blue-dot"></i><span>Debtors</span><b>{{ money(debtors, true) }}</b></div><div><i class="dot coral-dot"></i><span>Creditors</span><b>{{ money(creditors, true) }}</b></div><div><i class="dot yellow-dot"></i><span>Staff</span><b>{{ (records.employees || []).filter((row) => row.status === 'Active').length }} active</b></div></div><button class="text-link" @click="select('finance')">View financial records <ChevronRight :size="14" /></button></article></section>
          <section class="surface activity-panel"><div class="surface-heading"><div><p class="eyebrow">TODAY AT A GLANCE</p><h2>Operations overview</h2></div><span class="updated-label"><i></i>{{ !configured ? 'Demo records' : connectionStatus === true ? 'Supabase records' : connectionStatus === false ? 'Connection issue' : 'Checking connection' }}</span></div><div class="ops-grid"><button @click="select('loans')"><span class="ops-icon blue-bg"><HandCoins :size="17" /></span><span><b>{{ (records.loans || []).length }} loans</b><small>{{ (records.loans || []).filter((loan) => loan.status === 'In arrears').length }} require follow-up</small></span><ChevronRight :size="16" /></button><button @click="select('cleaning')"><span class="ops-icon green-bg"><Clock3 :size="17" /></span><span><b>{{ cleaningHours }} cleaning hours</b><small>{{ (records.cleaning_logs || []).length }} shift logs recorded</small></span><ChevronRight :size="16" /></button><button @click="select('management')"><span class="ops-icon yellow-bg"><ShieldCheck :size="17" /></span><span><b>{{ (records.employees || []).filter((row) => /management|board|committee/i.test(row.department || '')).length }} leaders</b><small>Management & governance</small></span><ChevronRight :size="16" /></button></div></section>
        </template>
        <template v-else><section class="page-heading"><div><p class="eyebrow">{{ current.eyebrow }}</p><h1>{{ current.title }}</h1><p class="heading-description">{{ section === 'finance' ? 'Track income, expenditure, assets, debtors and creditors.' : section === 'asset_management' ? 'Track assets controlled by the SACCO, including the existing FoFo operation; this is not a company-formation register.' : section === 'fofo_cashflow' ? 'Record verified FoFo income and operating costs separately from the SACCO’s own cash.' : section === 'loan_applications' ? 'Move applications through review, accepted guarantees, approval and cash-checked disbursement.' : section === 'loan_products' ? 'Configure product-specific guarantee cover and limits; agree policy values before live use.' : section === 'cleaning' ? 'Keep facilities shifts and cleaning hours accountable.' : section === 'contacts' ? 'Keep your cooperative’s working relationships close at hand.' : 'Review and maintain Kitui Soko Sacco records.' }}</p></div><button v-if="canCreate && current.add" class="button primary" @click="createRecord"><Plus :size="16" />{{ current.add }}</button></section>
          <section v-if="section === 'finance'" class="finance-mini-grid"><article><span>Assets</span><b>{{ money(assets, true) }}</b></article><article><span>Debtors</span><b>{{ money(debtors, true) }}</b></article><article><span>Creditors</span><b>{{ money(creditors, true) }}</b></article><article><span>Net surplus</span><b>{{ money(surplus, true) }}</b></article></section>
          <section v-if="section === 'loan_applications' || section === 'loans'" class="finance-mini-grid"><article><span>Free guarantor savings pool</span><b>{{ money(guaranteeCapacity, true) }}</b></article><article><span>Accepted guarantee exposure</span><b>{{ money(guaranteedExposure, true) }}</b></article><article><span>Available cash across accounts</span><b>{{ money(availableCash, true) }}</b></article><article><span>Active product policies</span><b>{{ (records.loan_products || []).filter((item) => item.status === 'Active').length }}</b></article></section>
          <section v-if="section === 'fofo_cashflow'" class="finance-mini-grid"><article><span>Verified FoFo income</span><b>{{ money(fofoIncome, true) }}</b></article><article><span>Operating costs</span><b>{{ money(fofoExpenses, true) }}</b></article><article><span>Net operating cashflow</span><b>{{ money(fofoNet, true) }}</b></article><article><span>Operating location</span><b>Mombasa · Coast</b></article></section>
          <section v-if="section === 'asset_management'" class="cleaning-banner"><span class="ops-icon yellow-bg"><BriefcaseBusiness :size="18" /></span><span><b>FoFo is tracked as an existing managed operating asset</b><small>3D-printing operation · Mombasa / Coast · book value remains zero until verified and valued</small></span></section>
          <section v-if="section === 'liquidity'" class="finance-mini-grid"><article><span>Available cash</span><b>{{ money(availableCash, true) }}</b></article><article><span>Active accounts</span><b>{{ (records.cash_accounts || []).filter((item) => item.status === 'Active').length }}</b></article><article><span>Cash movements</span><b>{{ (records.cash_movements || []).length }}</b></article><article><span>Loan book balance</span><b>{{ money(loanBook, true) }}</b></article></section>
          <section v-if="section === 'access'" class="cleaning-banner"><span class="ops-icon green-bg"><ShieldCheck :size="18" /></span><span><b>Owner holds full access; roles are least-privilege</b><small>Managers, finance, credit, assets, HR/office and board roles are scoped. Role assignments require the Supabase migration for server-side enforcement.</small></span></section>
          <section v-if="section === 'cleaning'" class="cleaning-banner"><span class="ops-icon green-bg"><Clock3 :size="18" /></span><span><b>{{ cleaningHours }} hours logged</b><small>Across {{ (records.cleaning_logs || []).length }} recorded shifts</small></span><span class="cleaning-note">Facility care, recorded</span></section>
          <section class="surface table-surface"><div class="table-toolbar"><div class="table-count"><b>{{ rows.length }}</b> {{ section === 'members' ? 'members' : section === 'loans' ? 'loans' : section === 'contacts' ? 'contacts' : 'records' }}</div><div class="table-actions"><label class="search-box"><Search :size="16" /><input v-model="query" type="search" placeholder="Search records" /></label><button class="button outline" @click="exportCsv"><Download :size="15" />Export</button></div></div><div class="table-scroll"><table><thead><tr><th v-for="[key, label] in current.cols" :key="key">{{ label }}</th><th></th></tr></thead><tbody><tr v-if="loading"><td :colspan="current.cols.length + 1" class="empty-state">Loading records…</td></tr><tr v-else-if="!rows.length"><td :colspan="current.cols.length + 1" class="empty-state">No matching records. Add one to get started.</td></tr><tr v-for="row in rows" v-else :key="row.id || row.user_id"><td v-for="[key] in current.cols" :key="key"><span v-if="key === 'name' || key === 'borrower'" class="table-person"><i>{{ String(row[key] || '?').split(' ').map((part) => part[0]).slice(0, 2).join('') }}</i><b>{{ cell(key, row[key]) }}</b></span><span v-else-if="key === 'status' || key === 'entry_type'" class="status-pill" :class="`status-${String(row[key]).toLowerCase().replaceAll(' ', '-')}`">{{ row[key] }}</span><template v-else>{{ cell(key, row[key]) }}</template></td><td class="row-actions"><button v-if="canEditRow(row)" class="icon-button" title="Edit record" @click="editRecord(row)"><Ellipsis :size="17" /></button><button v-if="canDeleteRow(row)" class="icon-button delete-action" title="Delete record" @click="remove(row)"><Trash2 :size="15" /></button></td></tr></tbody></table></div><footer class="table-footer"><span>Showing {{ rows.length }} records</span><span>{{ !configured ? 'Saved on this device' : connectionStatus === true ? 'Synced with Supabase' : 'Not synced' }} <Check :size="14" /></span></footer></section></template>
      </div>
    </section>
    <div v-if="modal" class="modal-backdrop" @click.self="modal = false"><section class="record-modal" role="dialog" aria-modal="true"><header class="modal-heading"><div><p class="eyebrow">{{ editing ? 'UPDATE RECORD' : 'NEW RECORD' }}</p><h2>{{ editing ? section === 'attendance' ? editing.clock_out ? 'Attendance complete' : 'Clock out' : 'Edit record' : current.add }}</h2></div><button class="icon-button" aria-label="Close dialog" @click="modal = false"><X :size="18" /></button></header><form @submit.prevent="save"><label v-for="[key, label, type, options] in current.fields" :key="key">{{ label }}<select v-if="type === 'select'" v-model="form[key]" required><option value="" disabled>Select {{ label.toLowerCase() }}</option><option v-for="option in fieldOptions(key, options)" :key="option" :value="option">{{ key === 'role' ? roleLabels[option] || option : option }}</option></select><input v-else v-model="form[key]" :type="type" :min="type === 'number' ? 0 : undefined" :step="type === 'number' ? 'any' : undefined" :readonly="role === 'staff' && section === 'attendance' && key === 'hours'" :required="fieldRequired(key)" /></label><footer class="modal-actions"><button type="button" class="button outline" @click="modal = false">Cancel</button><button class="button primary"><Check :size="16" />{{ editing ? section === 'attendance' ? 'Clock out' : 'Save changes' : 'Create record' }}</button></footer></form></section></div>
  </div>
</template>
