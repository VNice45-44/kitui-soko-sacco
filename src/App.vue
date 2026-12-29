<script setup>
import { computed, onMounted, ref } from 'vue'
import { Activity, ArrowDownRight, ArrowUpRight, Banknote, BookUser, BriefcaseBusiness, CalendarDays, Check, ChevronDown, ChevronRight, CircleHelp, Clock3, Download, Ellipsis, HandCoins, LayoutDashboard, LogOut, Menu, Plus, Search, ShieldCheck, Sparkles, Trash2, Users, Wallet, X } from '@lucide/vue'
import { supabase, getRecords, saveRecord, deleteRecord, subscribeToAuth } from './lib/saccoStore.js'
import { buildLoanSchedule } from './lib/loanModel.js'

const nav = [
  ['overview', 'Overview', LayoutDashboard], ['guide', 'How to use this workspace', CircleHelp], ['messages', 'Team requests', BookUser],
  ['members', 'Members & shares', Users], ['loans', 'Legacy loan history', HandCoins], ['loan_applications', 'Loan applications', HandCoins],
  ['loan_products', 'Loan products', HandCoins], ['guarantees', 'Guarantor book', ShieldCheck], ['installments', 'Repayment schedule', CalendarDays], ['repayments', 'Repayments', Banknote], ['repayment_reversals', 'Repayment corrections', ShieldCheck],
  ['finance', 'Finance & assets', Wallet], ['liquidity', 'Cash & liquidity', Banknote], ['cashbook', 'Cash movements', Banknote], ['asset_management', 'Managed assets', BriefcaseBusiness], ['fofo_cashflow', 'FoFo cashflow', Activity],
  ['savings_transactions', 'Savings ledger', Wallet], ['employees', 'Employees', Users], ['attendance', 'Attendance', Clock3], ['attendance_settings', 'Attendance review rules', Clock3], ['staff_expenses', 'Office expenses', Wallet],
  ['cleaning', 'Janitor & cleaning', Sparkles], ['contacts', 'Address book', BookUser], ['management', 'Management', ShieldCheck], ['access', 'People & roles', ShieldCheck],
]
const navGroups = [
  ['MY WORKSPACE', ['overview', 'guide', 'messages']],
  ['MEMBERS & CREDIT', ['members', 'savings_transactions', 'loans', 'loan_applications', 'loan_products', 'guarantees', 'installments', 'repayments', 'repayment_reversals']],
  ['FINANCE & ASSETS', ['finance', 'liquidity', 'cashbook', 'asset_management', 'fofo_cashflow']],
  ['PEOPLE & OFFICE', ['employees', 'attendance', 'attendance_settings', 'staff_expenses', 'cleaning']],
  ['ORGANIZATION', ['contacts', 'management', 'access']],
]
const config = {
  members: { title: 'Members & shareholders', eyebrow: 'MEMBER REGISTER', table: 'members', add: 'Add member', cols: [['name', 'Member'], ['member_no', 'Member number'], ['phone', 'Phone'], ['shares', 'Shares'], ['savings', 'Savings balance'], ['status', 'Status']], fields: [['name', 'Full name', 'text'], ['member_no', 'Member number', 'text'], ['phone', 'Phone number', 'tel'], ['shares', 'Shares held', 'number'], ['status', 'Status', 'select', ['Active', 'Pending', 'Dormant']]] },
  loans: { title: 'Legacy loan history', eyebrow: 'READ-ONLY LEGACY REGISTER', table: 'loans', add: '', cols: [['borrower', 'Borrower'], ['member_no', 'Member no.'], ['loan_type', 'Product'], ['principal', 'Principal'], ['balance', 'Balance'], ['due_date', 'Due date'], ['status', 'Status']] },
  loan_applications: { title: 'Loan applications & disbursement', eyebrow: 'CREDIT WORKFLOW', table: 'loan_applications', add: 'Start loan application', cols: [['loan_reference', 'Loan reference'], ['borrower', 'Borrower'], ['member_no', 'Member no.'], ['product_name', 'Product'], ['principal', 'Requested (KES)'], ['term_months', 'Months'], ['status', 'Stage'], ['disbursed_at', 'Disbursed']], fields: [['loan_reference', 'Unique loan reference', 'text'], ['borrower', 'Borrower name', 'text'], ['member_no', 'Borrower member no.', 'text'], ['product_name', 'Loan product', 'text'], ['principal', 'Requested amount (KES)', 'number'], ['term_months', 'Repayment term (months)', 'number'], ['first_due_date', 'First repayment due date', 'date'], ['status', 'Application stage', 'select', ['Draft', 'Submitted', 'Under review', 'Approved', 'Disbursed', 'Current', 'In arrears', 'Cleared', 'Rejected']], ['cash_account', 'Disbursement cash account', 'text']] },
  finance: { title: 'Finance & assets', eyebrow: 'BOOKS & POSITION', table: 'financial_entries', add: 'Add entry', cols: [['entry_type', 'Type'], ['description', 'Description'], ['category', 'Category'], ['amount', 'Amount'], ['date', 'Date'], ['counterparty', 'Counterparty']], fields: [['entry_type', 'Entry type', 'select', ['Income', 'Expense', 'Asset', 'Debtor', 'Creditor']], ['description', 'Description', 'text'], ['category', 'Category', 'text'], ['amount', 'Amount (KES)', 'number'], ['date', 'Date', 'date'], ['counterparty', 'Counterparty', 'text']] },
  employees: { title: 'Employees', eyebrow: 'PEOPLE & PAYROLL', table: 'employees', add: 'Add employee', cols: [['name', 'Employee'], ['role', 'Role'], ['department', 'Department'], ['phone', 'Phone'], ['status', 'Status']], fields: [['name', 'Full name', 'text'], ['role', 'Role', 'text'], ['department', 'Department', 'text'], ['phone', 'Phone number', 'tel'], ['status', 'Status', 'select', ['Active', 'On leave', 'Inactive']] ] },
  cleaning: { title: 'Janitor & cleaning log', eyebrow: 'FACILITIES & HOURS', table: 'cleaning_logs', add: 'Log cleaning shift', cols: [['employee', 'Team member'], ['area', 'Area'], ['hours', 'Hours'], ['date', 'Date'], ['status', 'Status']], fields: [['employee', 'Employee name', 'text'], ['area', 'Area cleaned', 'text'], ['hours', 'Hours worked', 'number'], ['date', 'Date', 'date'], ['status', 'Status', 'select', ['Complete', 'Scheduled', 'Missed']]] },
  contacts: { title: 'Organization address book', eyebrow: 'SACCO NETWORK', table: 'contacts', add: 'Add contact', cols: [['name', 'Contact'], ['organization', 'Organization'], ['category', 'Relationship'], ['phone', 'Phone'], ['email', 'Email'], ['location', 'Location']], fields: [['name', 'Contact name', 'text'], ['organization', 'Organization', 'text'], ['category', 'Relationship', 'select', ['Supplier', 'Bank', 'Co-operative', 'Government', 'Community', 'Other']], ['phone', 'Phone number', 'tel'], ['email', 'Email', 'email'], ['location', 'Location', 'text']] },
  management: { title: 'Management & governance', eyebrow: 'LEADERSHIP REGISTER', table: 'employees', add: 'Add leader', cols: [['name', 'Leader'], ['role', 'Position'], ['department', 'Committee'], ['phone', 'Phone'], ['status', 'Status']], fields: [['name', 'Full name', 'text'], ['role', 'Position', 'text'], ['department', 'Committee / board', 'text'], ['phone', 'Phone number', 'tel'], ['status', 'Status', 'select', ['Active', 'On leave', 'Inactive']]], filter: (row) => /management|board|committee/i.test(row.department || '') },
  loan_products: { title: 'Loan products & policy', eyebrow: 'CREDIT SETTINGS', table: 'loan_products', add: 'Add loan product', cols: [['name', 'Product'], ['guarantor_coverage_ratio', 'Guarantee cover'], ['interest_method', 'Interest method'], ['repayment_frequency', 'Frequency'], ['allow_advance_payments', 'Early instalments'], ['max_amount', 'Maximum principal'], ['interest_rate', 'Annual interest rate'], ['term_months', 'Term (months)'], ['status', 'Status']], fields: [['name', 'Product name', 'text'], ['guarantor_coverage_ratio', 'Required guarantor cover (e.g. 1 = 100%)', 'number'], ['max_amount', 'Maximum principal (KES)', 'number'], ['interest_rate', 'Annual interest rate (%)', 'number'], ['interest_method', 'Interest method', 'select', ['flat', 'reducing_balance', 'none']], ['repayment_frequency', 'Repayment frequency', 'select', ['monthly', 'fortnightly', 'weekly']], ['allow_advance_payments', 'Allow payment of future instalments?', 'select', ['No', 'Yes']], ['term_months', 'Maximum term (months)', 'number'], ['status', 'Status', 'select', ['Active', 'Inactive']] ] },
  installments: { title: 'Repayment schedule', eyebrow: 'DUE DATES & COLLECTION STATUS', table: 'loan_installments', add: '', cols: [['loan_reference', 'Loan reference'], ['installment_no', 'Installment'], ['due_date', 'Due date'], ['principal_due', 'Principal due'], ['interest_due', 'Interest due'], ['principal_paid', 'Principal paid'], ['interest_paid', 'Interest paid'], ['status', 'Status']] },
  fofo_cashflow: { title: 'FoFo operating cashflow', eyebrow: 'EXISTING OPERATION · MOMBASA / COAST', table: 'unit_cashflows', add: 'Record FoFo cashflow', cols: [['flow_type', 'Flow'], ['category', 'Category'], ['description', 'Description'], ['amount', 'Amount'], ['account_name', 'Cash account'], ['date', 'Date'], ['reference', 'Reference']], fields: [['flow_type', 'Cashflow type', 'select', ['Income', 'Expense']], ['category', 'Category', 'text'], ['description', 'Description', 'text'], ['amount', 'Amount (KES)', 'number'], ['account_name', 'Receiving / paying cash account', 'text'], ['date', 'Date', 'date'], ['reference', 'Receipt / transaction reference', 'text']] },
  guarantees: { title: 'Guarantor commitments', eyebrow: 'MEMBER EXPOSURE', table: 'guarantees', add: 'Record guarantee', cols: [['loan_reference', 'Loan'], ['guarantor', 'Guarantor'], ['member_no', 'Member no.'], ['amount', 'Pledged amount'], ['status', 'Status']], fields: [['loan_reference', 'Loan reference', 'text'], ['borrower_member_no', 'Borrower member no.', 'text'], ['guarantor', 'Guarantor name', 'text'], ['member_no', 'Guarantor member no.', 'text'], ['amount', 'Pledged amount (KES)', 'number'], ['status', 'Status', 'select', ['Pending', 'Accepted', 'Released', 'Called', 'Rejected']] ] },
  repayments: { title: 'Loan repayments', eyebrow: 'COLLECTIONS & ALLOCATION', table: 'loan_repayments', add: 'Record repayment', cols: [['loan_reference', 'Loan reference'], ['borrower', 'Borrower'], ['amount', 'Total received'], ['principal_paid', 'Principal applied'], ['interest_paid', 'Interest applied'], ['overpayment_to_savings', 'Savings excess'], ['date', 'Received'], ['reference', 'Receipt / reference']], fields: [['loan_reference', 'Loan reference', 'text'], ['borrower', 'Borrower', 'text'], ['amount', 'Total received (KES)', 'number'], ['date', 'Date received', 'date'], ['reference', 'Unique receipt / transaction reference', 'text']] },
  repayment_reversals: { title: 'Repayment correction requests', eyebrow: 'DUAL-CONTROL CORRECTIONS', table: 'loan_repayment_reversals', add: 'Request repayment reversal', cols: [['loan_reference', 'Loan reference'], ['repayment_id', 'Repayment ID'], ['reason', 'Reason'], ['status', 'Decision'], ['created_at', 'Requested']], fields: [['repayment_id', 'Posted repayment', 'select', []], ['reason', 'Reason for reversal', 'text'], ['status', 'Approval status', 'select', ['Pending', 'Approved', 'Rejected']]] },
  savings_transactions: { title: 'Member savings ledger', eyebrow: 'AUDITABLE MEMBER FUNDS', table: 'savings_transactions', add: 'Post savings transaction', cols: [['member_no', 'Member no.'], ['transaction_type', 'Transaction'], ['direction', 'Effect'], ['amount', 'Amount'], ['date', 'Date'], ['reference', 'Reference'], ['description', 'Description']], fields: [['member_no', 'Member number', 'text'], ['transaction_type', 'Transaction type', 'select', ['Deposit', 'Withdrawal', 'Adjustment']], ['direction', 'Savings effect', 'select', ['In', 'Out']], ['amount', 'Amount (KES)', 'number'], ['date', 'Transaction date', 'date'], ['reference', 'Unique transaction reference', 'text'], ['description', 'Reason / description', 'text']] },
  asset_management: { title: 'Managed assets & operations', eyebrow: 'ASSET REGISTER', table: 'assets', add: 'Register asset', cols: [['name', 'Asset / operation'], ['asset_type', 'Type'], ['managed_unit', 'Operating unit'], ['location', 'Location'], ['purchase_cost', 'Cost (KES)'], ['current_value', 'Book value (KES)'], ['status', 'Status']], fields: [['name', 'Asset / operating unit', 'text'], ['asset_type', 'Asset type', 'text'], ['managed_unit', 'Managed operation', 'text'], ['location', 'Location', 'text'], ['purchase_cost', 'Purchase cost (KES)', 'number'], ['current_value', 'Current book value (KES)', 'number'], ['status', 'Status', 'select', ['Active', 'Under valuation', 'Disposed']] ] },
  liquidity: { title: 'Cash accounts & liquidity', eyebrow: 'CASH CONTROL', table: 'cash_accounts', add: 'Add cash account', cols: [['name', 'Account'], ['account_type', 'Type'], ['opening_balance', 'Opening cash'], ['status', 'Status']], fields: [['name', 'Account name', 'text'], ['account_type', 'Account type', 'text'], ['opening_balance', 'Verified opening balance (KES)', 'number'], ['status', 'Status', 'select', ['Active', 'Inactive']] ] },
  cashbook: { title: 'Cash movements', eyebrow: 'APPEND-ONLY CASHBOOK', table: 'cash_movements', add: 'Record cash movement', cols: [['date', 'Date'], ['account_name', 'Account'], ['direction', 'Direction'], ['category', 'Category'], ['description', 'Description'], ['amount', 'Amount'], ['reference', 'Reference']], fields: [['date', 'Movement date', 'date'], ['account_name', 'Account name', 'text'], ['direction', 'Direction', 'select', ['In', 'Out']], ['category', 'Category', 'text'], ['description', 'Description', 'text'], ['amount', 'Amount (KES)', 'number'], ['reference', 'Receipt / transaction reference', 'text']] },
  attendance: { title: 'Employee attendance', eyebrow: 'PEOPLE & TIME', table: 'attendance', add: 'Clock attendance', cols: [['employee', 'Employee'], ['work_date', 'Date'], ['clock_in', 'Clock in'], ['clock_out', 'Clock out'], ['hours', 'Hours'], ['status', 'Status'], ['review_flag', 'Review']], fields: [['employee_id', 'Employee profile (stable ID)', 'select', []], ['employee', 'Employee name (display only)', 'text'], ['work_date', 'Work date', 'date'], ['clock_in', 'Clock in', 'time'], ['clock_out', 'Clock out', 'time'], ['hours', 'Hours worked', 'number'], ['status', 'Status', 'select', ['Present', 'Late', 'Absent', 'Leave']], ['correction_reason', 'HR correction reason', 'text']] },
  attendance_settings: { title: 'Attendance review rules', eyebrow: 'CONFIGURABLE · NON-PUNITIVE', table: 'attendance_review_settings', add: '', cols: [['missed_shift_threshold', 'Missed shifts to flag'], ['rolling_days', 'Review period (days)']], fields: [['missed_shift_threshold', 'Missed shifts before HR review', 'number'], ['rolling_days', 'Rolling review period (days)', 'number']] },
  staff_expenses: { title: 'Office & staff expenses', eyebrow: 'OPERATING COSTS', table: 'staff_expenses', add: 'Record office expense', cols: [['employee', 'Employee'], ['category', 'Expense category'], ['description', 'Description'], ['amount', 'Amount'], ['date', 'Date'], ['receipt_ref', 'Receipt']], fields: [['employee', 'Employee / claimant', 'text'], ['category', 'Expense category', 'text'], ['description', 'Description', 'text'], ['amount', 'Amount (KES)', 'number'], ['date', 'Date', 'date'], ['receipt_ref', 'Receipt / reference', 'text']] },
  access: { title: 'People & role access', eyebrow: 'LEAST-PRIVILEGE ACCESS', table: 'staff_profiles', add: '', cols: [['full_name', 'Staff member'], ['email', 'Email'], ['role', 'Role'], ['employee_id', 'Linked employee ID'], ['status', 'Access status']], fields: [['role', 'Assigned role', 'select', ['owner', 'admin', 'general_manager', 'finance_officer', 'credit_officer', 'asset_manager', 'hr_officer', 'board_member', 'staff']], ['employee_id', 'Linked employee profile', 'select', []], ['status', 'Access status', 'select', ['pending', 'active', 'suspended']]] },
  guide: { title: 'How to use this workspace', eyebrow: 'PRACTICAL GUIDE', table: 'guide_content', add: '', cols: [], fields: [] },
  messages: { title: 'Team requests & messages', eyebrow: 'ROLE-ROUTED WORKSPACE', table: 'internal_threads', add: 'Start a team request', cols: [['subject', 'Subject'], ['target_role', 'For team'], ['created_by_name', 'From'], ['status', 'Status'], ['updated_at', 'Last activity']], fields: [['target_role', 'Send to team', 'select', []], ['subject', 'Subject', 'text'], ['first_message', 'What do you need help with?', 'textarea']] },
}
const roleCatalog = [
  { role: 'owner', purpose: 'Organization-wide oversight and controlled access administration.' },
  { role: 'admin', purpose: 'Full administrative access retained for existing approved accounts.' },
  { role: 'general_manager', purpose: 'Daily operations, coordination, and authorized approvals.' },
  { role: 'finance_officer', purpose: 'Cash accounts, posted repayments, and financial controls.' },
  { role: 'credit_officer', purpose: 'Loan applications, product policy, guarantees, and credit decisions.' },
  { role: 'asset_manager', purpose: 'Managed assets, FoFo operations, and operating cashflows.' },
  { role: 'hr_officer', purpose: 'Employee records, attendance, profile links, and office operations.' },
  { role: 'board_member', purpose: 'Read-only oversight of permitted cooperative information.' },
  { role: 'staff', purpose: 'Personal attendance and role-routed team requests.' },
]
const section = ref('overview'), records = ref({}), loading = ref(true), query = ref(''), error = ref('')
const modal = ref(false), editing = ref(null), form = ref({}), mobileOpen = ref(false)
const selectedThread = ref(null), threadReplies = ref([]), replyDraft = ref('')
const messagesAvailable = ref(false), messagesError = ref('')
const session = ref(null), email = ref(''), password = ref(''), fullName = ref(''), authError = ref(''), authNotice = ref(''), authMode = ref('signin'), authBusy = ref(false), staffStatus = ref(null), staffProfile = ref(null), connectionStatus = ref(null)
const configured = Boolean(supabase)
const current = computed(() => config[section.value])
const currentNav = computed(() => nav.find(([id]) => id === section.value))
const role = computed(() => configured ? staffProfile.value?.role || 'staff' : 'owner')
const roleLabels = { owner: 'Owner', admin: 'Owner / administrator', general_manager: 'General manager', finance_officer: 'Finance officer', credit_officer: 'Credit officer', asset_manager: 'Asset manager', hr_officer: 'HR / office manager', board_member: 'Board member', staff: 'Staff member' }
const roleSections = {
  owner: nav.map(([id]) => id), admin: nav.map(([id]) => id),
  general_manager: ['overview', 'guide', 'messages', 'members', 'savings_transactions', 'loans', 'loan_applications', 'loan_products', 'guarantees', 'installments', 'repayments', 'repayment_reversals', 'finance', 'liquidity', 'cashbook', 'asset_management', 'fofo_cashflow', 'employees', 'attendance', 'attendance_settings', 'staff_expenses', 'cleaning', 'contacts', 'management'],
  finance_officer: ['overview', 'guide', 'messages', 'members', 'savings_transactions', 'loans', 'loan_applications', 'loan_products', 'guarantees', 'installments', 'repayments', 'repayment_reversals', 'finance', 'liquidity', 'cashbook', 'asset_management', 'fofo_cashflow', 'staff_expenses'],
  credit_officer: ['overview', 'guide', 'messages', 'members', 'savings_transactions', 'loans', 'loan_applications', 'loan_products', 'guarantees', 'installments', 'repayments'],
  asset_manager: ['overview', 'guide', 'messages', 'asset_management', 'fofo_cashflow', 'finance'],
  hr_officer: ['overview', 'guide', 'messages', 'employees', 'attendance', 'attendance_settings', 'staff_expenses', 'cleaning', 'access'],
  board_member: ['overview', 'guide', 'messages', 'members', 'savings_transactions', 'loans', 'loan_applications', 'installments', 'repayments', 'finance', 'asset_management', 'fofo_cashflow', 'management'],
  staff: ['overview', 'guide', 'messages', 'attendance'],
}
const visibleNavGroups = computed(() => navGroups.map(([label, ids]) => [label, nav.filter(([id]) => ids.includes(id) && (roleSections[role.value] || roleSections.staff).includes(id))]).filter(([, items]) => items.length))
function canRead(area) { return (roleSections[role.value] || roleSections.staff).includes(area) }
const canSeeFinancialOverview = computed(() => ['owner', 'admin', 'general_manager', 'finance_officer', 'board_member'].includes(role.value))
const roleDirectory = computed(() => roleCatalog.map((entry) => {
  const activeUsers = (records.value.staff_profiles || [])
    .filter((profile) => profile.role === entry.role && profile.status === 'active')
    .map((profile) => ({ ...profile, employee: (records.value.employees || []).find((employee) => employee.id === profile.employee_id) }))
  return { ...entry, activeUsers }
}))
const myAttendance = computed(() => (records.value.attendance || []).filter((row) => row.user_id && row.user_id === session.value?.user?.id).sort((a, b) => String(b.work_date).localeCompare(String(a.work_date))))
const roleChoices = computed(() => roleCatalog.filter((item) => item.role !== role.value).map((item) => item.role))
const guideQuery = ref('')
const guideTopics = computed(() => [
  { title: 'What this platform is for', text: 'Kitui Soko Sacco uses this workspace to coordinate membership, lending, savings records, managed assets, finance, staff and governance. Access is separated by role; records only become reliable when authorized people keep them current.' },
  { title: 'Member, shareholder and guarantor', text: 'A member is an admitted participant in the SACCO. A shareholder holds recorded shares; membership and shareholding should follow the SACCO rules and are not the same as being an employee or a system administrator. A guarantor is an eligible active member who voluntarily commits available savings to support a specific borrower and loan. Commitments reduce the savings available to guarantee other loans until the loan is cleared.' },
  { title: 'Employee and platform user', text: 'An employee is a person engaged by the SACCO under its employment and HR rules; being a member does not automatically make someone an employee. A platform user has a login and an assigned access role. A person may be both member and employee, but the records and permissions are separate. The Owner is the cooperative’s designated high-privilege platform role, not a synonym for every shareholder.' },
  { title: 'Onboard an employee and link attendance', text: 'HR first records the employee with their correct name, position, department and active status. The person requests a platform login. After an Owner or administrator activates the account and assigns the appropriate role, HR opens People & roles, edits that profile and links it to the matching active employee record. The employee signs in and clocks attendance; the stable employee link identifies the person even if their display name changes. HR can correct attendance with a reason; HR cannot assign roles or activate accounts.' },
  { title: 'Loan and guarantee journey', text: 'Register the member and configure an approved loan product first. Create an application for an active member, collect and accept eligible guarantor commitments, review it under the credit role, then approve and disburse under the separate authorized finance workflow. The accepted guarantor savings pool constrains coverage; available cash also constrains disbursement. The schedule tracks due dates, repayments are recorded against a unique reference, and corrections use a reversal request rather than editing a posted repayment.' },
  { title: 'FoFo and managed assets', text: 'FoFo is an existing 3D-printing operation managed as an asset and operating unit of the SACCO; this platform does not create a new company. The asset manager records verified FoFo income and expenses against an active SACCO cash account. Keep FoFo flows identifiable and separate from the SACCO’s own operating flows. The provisional valuation must be confirmed by an authorized valuation before formal reporting.' },
  { title: 'Books, evidence and limits', text: 'Use unique references and preserve supporting receipts, approvals and reasons. Posted financial entries should be corrected through controlled reversing or adjusting records, not silent edits. Current dashboards summarize entered records and do not by themselves constitute audited accounts, complete double-entry accounting, proof of cash held, or a connection to a payment provider.' },
])
const filteredGuideTopics = computed(() => {
  const search = guideQuery.value.trim().toLowerCase()
  return search ? guideTopics.value.filter((topic) => `${topic.title} ${topic.text}`.toLowerCase().includes(search)) : guideTopics.value
})
const canUpdateThread = (thread) => ['owner', 'admin'].includes(role.value) || thread.target_role === role.value
const formFields = computed(() => section.value === 'access' && role.value === 'hr_officer'
  ? current.value.fields.filter(([key]) => key === 'employee_id')
  : current.value?.fields || [])
const writableSections = {
  owner: nav.map(([id]) => id), admin: nav.map(([id]) => id),
  general_manager: ['members', 'savings_transactions', 'loan_applications', 'loan_products', 'guarantees', 'repayments', 'repayment_reversals', 'finance', 'liquidity', 'cashbook', 'asset_management', 'fofo_cashflow', 'employees', 'attendance', 'attendance_settings', 'staff_expenses', 'cleaning', 'contacts', 'management', 'messages'],
  finance_officer: ['savings_transactions', 'loan_applications', 'finance', 'liquidity', 'cashbook', 'repayments', 'repayment_reversals', 'staff_expenses', 'messages'],
  credit_officer: ['loan_applications', 'loan_products', 'guarantees', 'repayments', 'messages'],
  asset_manager: ['asset_management', 'fofo_cashflow', 'messages'],
  hr_officer: ['employees', 'attendance', 'attendance_settings', 'staff_expenses', 'cleaning', 'access', 'messages'],
  board_member: ['messages'], staff: ['attendance', 'messages'],
}
const canWrite = computed(() => (writableSections[role.value] || []).includes(section.value))
const canCreate = computed(() => canWrite.value && !(role.value === 'finance_officer' && section.value === 'loan_applications'))
const displayName = computed(() => staffProfile.value?.full_name?.trim() || session.value?.user?.user_metadata?.full_name?.trim() || session.value?.user?.email?.split('@')[0] || 'team')
const displayInitials = computed(() => displayName.value.split(/[\s._-]+/).filter(Boolean).slice(0, 2).map((part) => part[0]).join('').toUpperCase() || 'KS')
const staffRoleLabel = computed(() => configured ? roleLabels[role.value] || 'Staff member' : 'Owner access · local')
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
  if (section.value === 'attendance') {
    const settings = (records.value.attendance_review_settings || [])[0] || { missed_shift_threshold: 4, rolling_days: 30 }
    const cutoff = new Date()
    cutoff.setDate(cutoff.getDate() - Number(settings.rolling_days || 30))
    const missedDates = list.reduce((dates, row) => {
      if (row.status === 'Absent' && new Date(`${row.work_date}T00:00:00`) >= cutoff && row.employee_id) {
        dates[row.employee_id] ||= new Set()
        dates[row.employee_id].add(row.work_date)
      }
      return dates
    }, {})
    list = list.map((row) => ({ ...row, review_flag: (missedDates[row.employee_id]?.size || 0) >= Number(settings.missed_shift_threshold || 4) ? 'HR review recommended' : '—' }))
  }
  if (section.value === 'loan_applications') {
    list = list.map((row) => ({ ...row, status: servicingStatus(row) }))
  }
  const needle = query.value.trim().toLowerCase()
  return needle ? list.filter((row) => Object.values(row).some((value) => String(value ?? '').toLowerCase().includes(needle))) : list
})
const members = computed(() => (records.value.members || []).filter((row) => row.status === 'Active').length)
const savings = computed(() => (records.value.members || []).reduce((sum, row) => sum + Number(row.savings || 0), 0))
const loanBook = computed(() => (records.value.loan_installments || []).reduce((sum, row) => sum + Math.max(0, Number(row.principal_due || 0) - Number(row.principal_paid || 0)), 0))
const fofoIncome = computed(() => (records.value.unit_cashflows || []).filter((row) => row.flow_type === 'Income').reduce((sum, row) => sum + Number(row.amount || 0), 0))
const fofoExpenses = computed(() => (records.value.unit_cashflows || []).filter((row) => row.flow_type === 'Expense').reduce((sum, row) => sum + Number(row.amount || 0), 0))
const fofoNet = computed(() => fofoIncome.value - fofoExpenses.value)
const managedAssetValue = computed(() => (records.value.assets || []).filter((asset) => asset.status !== 'Disposed').reduce((sum, asset) => sum + Number(asset.current_value || 0), 0))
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
  if (section.value === 'repayment_reversals' && key === 'repayment_id') return (records.value.loan_repayments || []).map((item) => ({ value: item.id, label: `${item.loan_reference} · ${item.reference} · ${money(item.amount)}` }))
  if (section.value === 'repayment_reversals' && key === 'status') {
    if (role.value === 'finance_officer') return ['Pending']
    if (editing.value?.status === 'Pending' && ['owner', 'admin', 'general_manager'].includes(role.value)) return ['Approved', 'Rejected']
    return ['Pending']
  }
  if (section.value === 'messages' && key === 'target_role') return roleChoices.value.map((item) => ({ value: item, label: roleLabels[item] || item }))
  if (section.value === 'access' && key === 'employee_id') return [{ value: '', label: 'No linked employee' }, ...(records.value.employees || []).filter((item) => item.status === 'Active').map((item) => ({ value: item.id, label: `${item.name} · ${item.department || item.role || 'Staff'}` }))]
  if (section.value === 'attendance' && key === 'employee_id') {
    if (role.value === 'staff') return staffProfile.value?.employee_id ? [{ value: staffProfile.value.employee_id, label: displayName.value }] : []
    return (records.value.employees || []).filter((item) => item.status === 'Active').map((item) => ({ value: item.id, label: `${item.name} · ${item.department || item.role || 'Staff'}` }))
  }
  if (section.value !== 'loan_applications' || key !== 'status') return options
  if (role.value === 'finance_officer') return editing.value?.status === 'Approved' ? ['Disbursed'] : []
  if (role.value === 'credit_officer') return editing.value?.status === 'Under review' ? ['Approved', 'Rejected'] : options.filter((item) => ['Draft', 'Submitted', 'Under review', 'Rejected'].includes(item))
  return options
}
function canEditRow(row) {
  if (!canWrite.value) return false
  if (section.value === 'messages') return false
  if (section.value === 'access' && role.value === 'hr_officer') return true
  if (section.value === 'loans' || section.value === 'savings_transactions') return false
  if (section.value === 'repayment_reversals') return row.status === 'Pending' && ['owner', 'admin', 'general_manager'].includes(role.value)
  if (['cashbook', 'repayments', 'installments', 'fofo_cashflow'].includes(section.value)) return false
  if (section.value === 'attendance' && role.value === 'staff') return !row.clock_out && row.user_id === session.value?.user?.id
  if (section.value === 'loan_applications' && role.value === 'finance_officer') return row.status === 'Approved'
  if (section.value === 'loan_applications' && role.value === 'credit_officer') return !['Disbursed', 'Current', 'In arrears', 'Cleared', 'Rejected'].includes(row.status)
  return true
}
function canDeleteRow(row) {
  if (!canWrite.value || ['access', 'cashbook', 'repayments', 'repayment_reversals', 'installments', 'fofo_cashflow'].includes(section.value)) return false
  if (section.value === 'loans' || section.value === 'savings_transactions' || section.value === 'attendance_settings') return false
  if (section.value === 'members' && (records.value.savings_transactions || []).some((transaction) => transaction.member_no === row.member_no)) return false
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
  return `KES ${new Intl.NumberFormat('en-KE', { minimumFractionDigits: 2, maximumFractionDigits: 2 }).format(amount)}`
}
function kenyaDate(date = new Date()) {
  const parts = new Intl.DateTimeFormat('en-CA', { timeZone: 'Africa/Nairobi', year: 'numeric', month: '2-digit', day: '2-digit' }).formatToParts(date)
  return `${parts.find((part) => part.type === 'year')?.value}-${parts.find((part) => part.type === 'month')?.value}-${parts.find((part) => part.type === 'day')?.value}`
}
function kenyaTime(date = new Date()) {
  return new Intl.DateTimeFormat('en-GB', { timeZone: 'Africa/Nairobi', hour: '2-digit', minute: '2-digit', hourCycle: 'h23' }).format(date)
}
function kenyaTimestamp(value) {
  return value ? new Intl.DateTimeFormat('en-KE', { timeZone: 'Africa/Nairobi', dateStyle: 'medium', timeStyle: 'short' }).format(new Date(value)) : ''
}
function cell(key, value) {
  if (['savings', 'amount', 'principal', 'balance', 'purchase_cost', 'current_value', 'opening_balance', 'principal_due', 'interest_due', 'principal_paid', 'interest_paid', 'overpayment_to_savings'].includes(key)) return money(value, true)
  if (key === 'employee_id') return (records.value.employees || []).find((item) => item.id === value)?.name || value || 'Unlinked'
  if (key === 'guarantor_coverage_ratio') return `${(Number(value || 0) * 100).toLocaleString('en-KE')}%`
  if (key === 'interest_rate') return `${Number(value || 0).toLocaleString('en-KE')}% p.a.`
  if (key === 'role') return roleLabels[value] || value
  if (key === 'interest_method') return value === 'reducing_balance' ? 'Reducing balance' : value === 'flat' ? 'Flat rate' : value === 'none' ? 'No interest' : value
  if (key === 'allow_advance_payments') return value ? 'Allowed' : 'Not allowed'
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
      owner: ['members', 'savings_transactions', 'employees', 'loans', 'financial_entries', 'cleaning_logs', 'contacts', 'managed_units', 'assets', 'unit_cashflows', 'loan_products', 'loan_applications', 'guarantees', 'loan_installments', 'loan_repayments', 'loan_repayment_reversals', 'cash_accounts', 'cash_movements', 'attendance', 'attendance_review_settings', 'attendance_corrections', 'staff_expenses'],
      admin: ['members', 'savings_transactions', 'employees', 'loans', 'financial_entries', 'cleaning_logs', 'contacts', 'managed_units', 'assets', 'unit_cashflows', 'loan_products', 'loan_applications', 'guarantees', 'loan_installments', 'loan_repayments', 'loan_repayment_reversals', 'cash_accounts', 'cash_movements', 'attendance', 'attendance_review_settings', 'attendance_corrections', 'staff_expenses'],
      general_manager: ['members', 'savings_transactions', 'employees', 'loans', 'financial_entries', 'cleaning_logs', 'contacts', 'managed_units', 'assets', 'unit_cashflows', 'loan_products', 'loan_applications', 'guarantees', 'loan_installments', 'loan_repayments', 'loan_repayment_reversals', 'cash_accounts', 'cash_movements', 'attendance', 'attendance_review_settings', 'attendance_corrections', 'staff_expenses'],
      finance_officer: ['members', 'savings_transactions', 'loans', 'loan_products', 'loan_applications', 'guarantees', 'loan_installments', 'loan_repayments', 'loan_repayment_reversals', 'financial_entries', 'managed_units', 'assets', 'unit_cashflows', 'cash_accounts', 'cash_movements', 'staff_expenses'],
      credit_officer: ['members', 'savings_transactions', 'loans', 'loan_products', 'loan_applications', 'guarantees', 'loan_installments', 'loan_repayments'],
      asset_manager: ['financial_entries', 'managed_units', 'assets', 'unit_cashflows'],
      hr_officer: ['employees', 'cleaning_logs', 'attendance', 'attendance_review_settings', 'attendance_corrections', 'staff_expenses'],
      board_member: ['members', 'savings_transactions', 'employees', 'loans', 'loan_applications', 'loan_installments', 'loan_repayments', 'financial_entries', 'contacts', 'managed_units', 'assets', 'unit_cashflows'],
      staff: ['attendance'],
    }
    if (['owner', 'admin', 'hr_officer'].includes(role.value)) tablesByRole[role.value].push('staff_profiles')
    const tables = tablesByRole[role.value] || tablesByRole.staff
    records.value = Object.fromEntries(await Promise.all(tables.map(async (table) => [table, await getRecords(table)])))
    records.value.internal_threads = []
    records.value.internal_thread_replies = []
    messagesError.value = ''
    try {
      const [threads, replies] = await Promise.all([getRecords('internal_threads'), getRecords('internal_thread_replies')])
      records.value.internal_threads = threads
      records.value.internal_thread_replies = replies
      messagesAvailable.value = true
    } catch (issue) {
      messagesAvailable.value = false
      messagesError.value = `Team requests are not available: ${issue.message || 'the workspace messaging schema or access policy is missing.'}`
    }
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
  form.value = Object.fromEntries(formFields.value.map(([key, , type]) => [key, type === 'date' ? kenyaDate(now) : type === 'time' ? key === 'clock_out' ? '' : kenyaTime(now) : key === 'employee' ? displayName.value : key === 'hours' ? 0 : '']))
  if (section.value === 'loan_products') form.value.allow_advance_payments = 'No'
  if (section.value === 'attendance') {
    form.value.status = 'Present'
    const employee = staffProfile.value?.employee_id
      ? (records.value.employees || []).find((item) => item.id === staffProfile.value.employee_id)
      : (records.value.employees || []).find((item) => item.name.trim().toLowerCase() === displayName.value.trim().toLowerCase())
    form.value.employee_id = employee?.id || staffProfile.value?.employee_id || ''
    form.value.employee = employee?.name || displayName.value
  }
  if (section.value === 'repayment_reversals') form.value.status = 'Pending'
  modal.value = true
}
function editRecord(row) {
  editing.value = row
  form.value = Object.fromEntries(formFields.value.map(([key, , type]) => [key, key === 'allow_advance_payments' ? row[key] ? 'Yes' : 'No' : type === 'time' && row[key] ? String(row[key]).slice(0, 5) : row[key] ?? '']))
  modal.value = true
}
function fieldRequired(key) {
  if (section.value === 'access' && key === 'employee_id') return false
  return !(section.value === 'attendance' && (key === 'clock_out' && !editing.value || key === 'correction_reason' && !['hr_officer', 'owner', 'admin', 'general_manager'].includes(role.value)))
}
async function save() {
  const payload = { ...form.value }
  if (section.value === 'messages' && !messagesAvailable.value) { error.value = messagesError.value || 'Team requests are not available.'; return }
  for (const [key, , type] of formFields.value) if (type === 'number') payload[key] = Number(payload[key] || 0)
  if (section.value === 'access' && !payload.employee_id) payload.employee_id = null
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
    if (Number(payload.amount) <= 0 || !payload.reference?.trim()) { error.value = 'Enter a positive received amount and a unique receipt reference.'; return }
  }
  if (section.value === 'savings_transactions' && (Number(payload.amount) <= 0 || !payload.reference?.trim() || (payload.transaction_type === 'Deposit' && payload.direction !== 'In') || (payload.transaction_type === 'Withdrawal' && payload.direction !== 'Out'))) { error.value = 'Enter a positive amount, unique reference, and matching transaction direction.'; return }
  if (section.value === 'repayment_reversals' && (!payload.repayment_id || !payload.reason?.trim())) { error.value = 'Select a posted repayment and explain why it needs correction.'; return }
  if (section.value === 'attendance_settings' && (!Number.isInteger(payload.missed_shift_threshold) || payload.missed_shift_threshold < 1 || payload.missed_shift_threshold > 30 || !Number.isInteger(payload.rolling_days) || payload.rolling_days < 1 || payload.rolling_days > 365)) { error.value = 'Choose a threshold from 1–30 shifts and a review period from 1–365 days.'; return }
  if (section.value === 'attendance') {
    if (role.value === 'staff') payload.employee_id = staffProfile.value?.employee_id || ''
    const employee = (records.value.employees || []).find((item) => item.id === payload.employee_id && item.status === 'Active')
    if (role.value === 'staff') {
      if (!staffProfile.value?.employee_id || payload.employee_id !== staffProfile.value.employee_id) { error.value = 'Ask HR to link your active employee profile before clocking attendance.'; return }
      payload.employee = displayName.value
    } else {
      if (!employee) { error.value = 'Select an active employee with a stable employee ID.'; return }
      payload.employee = employee.name
    }
    if (editing.value && ['hr_officer', 'owner', 'admin', 'general_manager'].includes(role.value) && !payload.correction_reason?.trim()) { error.value = 'Attendance corrections require a reason for the audit record.'; return }
    if (editing.value && payload.clock_out) {
      const start = new Date(`${payload.work_date}T${payload.clock_in}:00`)
      const end = new Date(`${payload.work_date}T${payload.clock_out}:00`)
      if (end <= start) end.setDate(end.getDate() + 1)
      payload.hours = Math.round(((end - start) / 3600000) * 100) / 100
    }
    if (!editing.value) payload.user_id = configured && role.value === 'staff' ? session.value?.user?.id : null
  }
  if (section.value === 'loan_products') payload.allow_advance_payments = payload.allow_advance_payments === 'Yes'
  if (section.value === 'messages' && (!payload.target_role || !payload.subject?.trim() || !payload.first_message?.trim())) { error.value = 'Choose a destination team, a subject, and a message.'; return }
  if (section.value === 'messages' && !configured) {
    payload.status = 'open'
    payload.created_at = new Date().toISOString()
    payload.updated_at = payload.created_at
  }
  if (section.value === 'fofo_cashflow') payload.managed_unit = 'FoFo'
  const identity = editing.value ? (editing.value.user_id ? { user_id: editing.value.user_id } : { id: editing.value.id }) : {}
  const author = section.value === 'messages' ? { created_by_name: displayName.value, created_by_role: role.value } : {}
  try { await saveRecord(current.value.table, { ...payload, ...identity, ...author }); modal.value = false; await load() }
  catch (issue) { error.value = issue.message || 'Could not save this record.' }
}
async function openThread(thread) {
  if (!messagesAvailable.value) { error.value = messagesError.value || 'Team requests are not available.'; return }
  selectedThread.value = thread
  replyDraft.value = ''
  try {
    threadReplies.value = await getRecords('internal_thread_replies')
    threadReplies.value = threadReplies.value.filter((reply) => reply.thread_id === thread.id).sort((a, b) => String(a.created_at).localeCompare(String(b.created_at)))
  } catch (issue) { error.value = issue.message || 'Could not load this conversation.' }
}
async function sendReply() {
  if (!messagesAvailable.value || !selectedThread.value || !replyDraft.value.trim()) return
  try {
    await saveRecord('internal_thread_replies', { thread_id: selectedThread.value.id, message: replyDraft.value.trim(), sender_name: displayName.value, ...(!configured ? { created_at: new Date().toISOString() } : {}) })
    replyDraft.value = ''
    await openThread(selectedThread.value)
    await load()
  } catch (issue) { error.value = issue.message || 'Could not send this message.' }
}
async function updateThreadStatus(thread, status) {
  if (!messagesAvailable.value) { error.value = messagesError.value || 'Team requests are not available.'; return }
  try {
    await saveRecord('internal_threads', { ...thread, status, updated_at: new Date().toISOString() })
    await load()
    if (selectedThread.value?.id === thread.id) selectedThread.value = (records.value.internal_threads || []).find((item) => item.id === thread.id) || selectedThread.value
  } catch (issue) { error.value = issue.message || 'Could not update this request.' }
}
async function remove(row) {
  if (!window.confirm('Delete this record? This cannot be undone.')) return
  try { await deleteRecord(current.value.table, row.id || row.user_id); await load() }
  catch (issue) { error.value = issue.message || 'Could not delete this record.' }
}
async function checkStaffAccess(user) {
  authError.value = ''
  const { data, error: issue } = await supabase.from('staff_profiles').select('full_name,email,role,status,employee_id').eq('user_id', user.id).maybeSingle()
  if (issue) {
    staffStatus.value = 'setup'
    staffProfile.value = null
    authError.value = issue.code === 'PGRST205' ? 'The staff access setup is not yet available for this workspace.' : 'Could not read your staff profile. Check the connection settings and staff access policies.'
    return
  }
  if (!data) {
    staffStatus.value = 'setup'
    staffProfile.value = null
    authError.value = 'No staff profile exists for this login. Ask an administrator to finish setting up and approving your account.'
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
        <p class="auth-copy">{{ staffStatus === 'pending' ? 'An administrator must approve your account before you can access SACCO records.' : staffStatus === 'suspended' ? 'Contact a SACCO administrator to review your access.' : 'Ask an administrator to finish setting up your staff access.' }}</p>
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
        <div class="auth-foot"><ShieldCheck :size="14" />Your account is protected</div>
      </template>
    </section>
    <aside class="auth-side"><div><span>UKULIMA NI UTAJIRI</span><h2>Growing together,<br />one member at a time.</h2><p>Kitui County · Kenya</p></div></aside>
  </main>
  <div v-else class="app-shell">
    <aside class="sidebar" :class="{ 'sidebar-open': mobileOpen }">
      <a class="brand-lockup" href="#" @click.prevent="select('overview')"><span class="brand-mark"><Activity :size="19" /></span><span><strong>kitui soko</strong><small>SACCO OPERATIONS</small></span></a>
      <div class="workspace-switcher"><span class="workspace-avatar">KS</span><span class="workspace-name"><b>Kitui Soko Sacco</b><small>Kitui County, Kenya</small></span><ChevronDown :size="15" /></div>
      <nav class="main-nav" aria-label="Main navigation"><div v-for="[group, items] in visibleNavGroups" :key="group" class="nav-group"><p class="nav-group-label">{{ group }}</p><button v-for="[id, label, icon] in items" :key="id" class="nav-item" :class="{ active: section === id }" @click="select(id)"><component :is="icon" :size="17" :stroke-width="1.8" /><span>{{ label }}</span><ChevronRight v-if="section === id" :size="14" class="nav-chevron" /></button></div></nav>
      <div class="sidebar-spacer"></div>
      <div class="sync-card"><span class="sync-icon"><Check :size="14" /></span><span><b>{{ !configured ? 'Local workspace' : connectionStatus === true ? 'Workspace ready' : connectionStatus === false ? 'Connection issue' : 'Connecting' }}</b><small>{{ !configured ? 'Changes save on this device' : connectionStatus === true ? 'Records are up to date' : connectionStatus === false ? 'Check connection settings' : 'Checking access' }}</small></span></div>
      <button class="profile-button" @click="configured ? signOut() : null"><span class="profile-avatar">{{ displayInitials }}</span><span class="profile-name"><b>{{ displayName }}</b><small>{{ profileDetail }}</small></span><component :is="configured ? LogOut : Ellipsis" :size="17" /></button>
    </aside>
    <section class="main-column"><header class="topbar"><button class="icon-button mobile-menu-button" aria-label="Toggle navigation" @click="mobileOpen = !mobileOpen"><Menu :size="19" /></button><div class="breadcrumbs"><span>Kitui Soko Sacco</span><ChevronRight :size="14" /><b>{{ currentNav?.[1] || 'Overview' }}</b></div><div class="topbar-actions"><span class="local-date"><CalendarDays :size="15" />{{ new Intl.DateTimeFormat('en-KE', { weekday: 'short', day: 'numeric', month: 'short' }).format(new Date()) }}</span><button class="icon-button help-button" title="Open the practical guide" @click="select('guide')"><CircleHelp :size="17" /></button><span class="topbar-avatar">{{ displayInitials }}</span></div></header>
      <div class="page-content" :class="{ 'new-overview': section === 'overview', 'guide-active': section === 'guide', 'directory-active': section === 'access', 'messages-active': section === 'messages' }"><div v-if="error" class="alert-banner"><span>{{ error }}</span><button class="icon-button" aria-label="Dismiss alert" @click="error = ''"><X :size="16" /></button></div>
        <section v-if="section === 'overview'" class="role-overview">
          <div class="page-heading overview-heading"><div><p class="eyebrow">{{ configured ? 'SACCO WORKSPACE' : 'LOCAL WORKSPACE' }} <i></i> {{ new Intl.DateTimeFormat('en-KE', { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }).format(new Date()).toUpperCase() }}</p><h1>{{ role === 'staff' ? `Welcome, ${displayName}` : `Good morning, ${displayName}` }}</h1><p class="heading-description">{{ role === 'staff' ? 'Your personal work tools and attendance.' : 'A role-scoped view of current cooperative records.' }}</p></div><button v-if="canWrite && canRead('members')" class="button primary" @click="select('members')"><Plus :size="16" />Add a member</button></div>
          <section v-if="canSeeFinancialOverview || role === 'credit_officer'" class="metric-grid">
            <article v-if="canRead('members')" class="metric-card"><div class="metric-top"><span>Active members</span><span class="metric-icon coral"><Users :size="17" /></span></div><div class="metric-value">{{ members.toLocaleString('en-KE') }}</div><div class="metric-foot"><span>From the current member register</span></div></article>
            <article v-if="canSeeFinancialOverview || role === 'credit_officer'" class="metric-card"><div class="metric-top"><span>Total member savings</span><span class="metric-icon green"><Banknote :size="17" /></span></div><div class="metric-value metric-money">{{ money(savings, true) }}</div><div class="metric-foot"><span>Aggregate across all members</span></div></article>
            <article v-if="canRead('loan_applications')" class="metric-card"><div class="metric-top"><span>Outstanding loan principal</span><span class="metric-icon blue"><HandCoins :size="17" /></span></div><div class="metric-value metric-money">{{ money(loanBook, true) }}</div><div class="metric-foot"><span>From scheduled loan balances</span></div></article>
            <article v-if="canSeeFinancialOverview" class="metric-card"><div class="metric-top"><span>Recorded net result</span><span class="metric-icon yellow"><Activity :size="17" /></span></div><div class="metric-value metric-money">{{ money(surplus, true) }}</div><div class="metric-foot"><span>Income less expenses entered in the books</span></div></article>
          </section>
          <section v-if="role === 'staff'" class="role-home-grid">
            <article class="surface role-home-card"><p class="eyebrow">YOUR ATTENDANCE</p><h2>{{ myAttendance.some((row) => !row.clock_out) ? 'You are clocked in' : 'No open shift' }}</h2><p>{{ myAttendance[0] ? `Last entry: ${myAttendance[0].work_date}` : 'Your attendance history will appear here.' }}</p><button class="button outline" @click="select('attendance')">Open attendance</button></article>
            <article class="surface role-home-card"><p class="eyebrow">NEED HELP?</p><h2>Contact the right team</h2><p>Send a private request to HR or another responsible role. Replies stay in this workspace.</p><button class="button primary" @click="select('messages')">Open team requests</button></article>
          </section>
          <section v-if="role === 'hr_officer'" class="metric-grid">
            <article class="metric-card"><div class="metric-top"><span>Active employees</span><span class="metric-icon coral"><Users :size="17" /></span></div><div class="metric-value">{{ (records.employees || []).filter((row) => row.status === 'Active').length }}</div><div class="metric-foot"><span>Current employee records</span></div></article>
            <article class="metric-card"><div class="metric-top"><span>Linked staff accounts</span><span class="metric-icon green"><ShieldCheck :size="17" /></span></div><div class="metric-value">{{ (records.staff_profiles || []).filter((profile) => profile.employee_id && profile.status === 'active').length }}</div><div class="metric-foot"><span>Active profiles linked to an employee</span></div></article>
            <article class="metric-card"><div class="metric-top"><span>Today's attendance</span><span class="metric-icon blue"><Clock3 :size="17" /></span></div><div class="metric-value">{{ (records.attendance || []).filter((row) => row.work_date === kenyaDate()).length }}</div><div class="metric-foot"><span>Clock entries recorded today</span></div></article>
          </section>
          <section v-if="role === 'asset_manager'" class="metric-grid">
            <article class="metric-card"><div class="metric-top"><span>Managed asset value</span><span class="metric-icon yellow"><BriefcaseBusiness :size="17" /></span></div><div class="metric-value metric-money">{{ money(managedAssetValue, true) }}</div><div class="metric-foot"><span>Current recorded book values</span></div></article>
            <article class="metric-card"><div class="metric-top"><span>FoFo income recorded</span><span class="metric-icon green"><Banknote :size="17" /></span></div><div class="metric-value metric-money">{{ money(fofoIncome, true) }}</div><div class="metric-foot"><span>Recorded operating cash inflows</span></div></article>
            <article class="metric-card"><div class="metric-top"><span>FoFo net cashflow</span><span class="metric-icon blue"><Activity :size="17" /></span></div><div class="metric-value metric-money">{{ money(fofoNet, true) }}</div><div class="metric-foot"><span>Recorded income less expenses</span></div></article>
          </section>
          <section v-if="canSeeFinancialOverview" class="overview-snapshot surface"><div class="surface-heading"><div><p class="eyebrow">FINANCIAL SNAPSHOT</p><h2>Recorded position</h2></div><button class="button outline" @click="select('finance')">Open books</button></div><div class="snapshot-list"><div><i class="dot teal"></i><span>Assets</span><b>{{ money(assets, true) }}</b></div><div><i class="dot blue-dot"></i><span>Debtors</span><b>{{ money(debtors, true) }}</b></div><div><i class="dot coral-dot"></i><span>Creditors</span><b>{{ money(creditors, true) }}</b></div></div><p class="snapshot-note">Totals reflect records entered in the platform; they are not a verified balance sheet or audited accounts.</p></section>
          <section v-if="role === 'hr_officer' || role === 'asset_manager' || role === 'credit_officer'" class="surface role-home-card"><p class="eyebrow">YOUR WORKSPACE</p><h2>{{ roleLabels[role] }}</h2><p>{{ role === 'hr_officer' ? 'Maintain employee records, link active logins to employee profiles, and review attendance.' : role === 'asset_manager' ? 'Track FoFo as an existing managed operating asset and record its cashflows separately.' : 'Review applications, approved product terms, guarantor commitments, and servicing.' }}</p><button v-if="role === 'hr_officer'" class="button outline" @click="select('access')">Open people & roles</button><button v-else-if="role === 'asset_manager'" class="button outline" @click="select('asset_management')">Open managed assets</button><button v-else class="button outline" @click="select('loan_applications')">Open loan applications</button></section>
        </section>
        <section v-if="section === 'guide'" class="guide-page">
          <header class="page-heading"><div><p class="eyebrow">PRACTICAL GUIDE</p><h1>How to use this workspace</h1><p class="heading-description">Understand the records, roles and steps behind everyday work.</p></div><label class="search-box guide-search"><Search :size="16" /><input v-model="guideQuery" type="search" placeholder="Search the guide" /></label></header>
          <div class="guide-grid"><article v-for="topic in filteredGuideTopics" :key="topic.title" class="surface guide-topic"><h2>{{ topic.title }}</h2><p>{{ topic.text }}</p></article><p v-if="!filteredGuideTopics.length" class="empty-state">No guide topics match that search.</p></div>
          <section class="surface role-catalog"><div class="surface-heading"><div><p class="eyebrow">ACCESS LEVELS</p><h2>Platform roles</h2></div><button v-if="canRead('access')" class="text-link" @click="select('access')">See current assignments <ChevronRight :size="14" /></button></div><div class="role-catalog-list"><article v-for="item in roleCatalog" :key="item.role"><b>{{ roleLabels[item.role] }}</b><p>{{ item.purpose }}</p></article></div></section>
        </section>
        <section v-if="section === 'access'" class="directory-page">
          <header class="page-heading"><div><p class="eyebrow">LIVE ROLE DIRECTORY</p><h1>Available roles & filled positions</h1><p class="heading-description">Active assignments update from staff profiles. HR can link an active login to an employee record; only Owners/admins manage role and account status.</p></div></header>
          <div class="directory-grid"><article v-for="item in roleDirectory" :key="item.role" class="surface directory-card"><div class="directory-title"><h2>{{ roleLabels[item.role] }}</h2><span class="status-pill">{{ item.activeUsers.length }} active</span></div><p>{{ item.purpose }}</p><div v-if="item.activeUsers.length" class="directory-names"><span v-for="person in item.activeUsers" :key="person.user_id">{{ person.employee ? `${person.full_name} · ${person.employee.role}` : person.full_name || person.email || 'Staff account' }}</span></div><div v-else class="directory-names directory-empty">No active account assigned</div></article></div>
        </section>
        <section v-if="section === 'messages'" class="message-page">
          <header class="page-heading"><div><p class="eyebrow">PRIVATE, ROLE-ROUTED WORKSPACE</p><h1>{{ selectedThread ? selectedThread.subject : 'Team requests & messages' }}</h1><p class="heading-description">{{ selectedThread ? `${roleLabels[selectedThread.target_role] || selectedThread.target_role} · ${selectedThread.status}` : 'Send a request to HR or another responsible team. Only the requester, assigned role and platform administrators can view it.' }}</p></div><div class="message-heading-actions"><button v-if="selectedThread" class="button outline" @click="selectedThread = null">Back to requests</button><button v-else-if="canCreate && messagesAvailable" class="button primary" @click="createRecord"><Plus :size="16" />Start a team request</button></div></header>
          <p v-if="messagesError" class="inline-error message-schema-warning">{{ messagesError }}</p>
          <section v-if="selectedThread && messagesAvailable" class="surface thread-detail">
            <div class="thread-messages"><article class="thread-message"><div><b>{{ selectedThread.created_by_name }}</b><small>{{ kenyaTimestamp(selectedThread.created_at) }} · sent to {{ roleLabels[selectedThread.target_role] || selectedThread.target_role }}</small></div><p>{{ selectedThread.first_message }}</p></article><article v-for="reply in threadReplies" :key="reply.id" class="thread-message"><div><b>{{ reply.sender_name }}</b><small>{{ kenyaTimestamp(reply.created_at) }}</small></div><p>{{ reply.message }}</p></article></div>
            <div v-if="selectedThread.status !== 'resolved'" class="reply-composer"><label for="thread-reply">Reply to this request</label><textarea id="thread-reply" v-model="replyDraft" rows="3" maxlength="4000" placeholder="Write a reply…"></textarea><div><button class="button outline" v-if="canUpdateThread(selectedThread) && selectedThread.status === 'open'" @click="updateThreadStatus(selectedThread, 'in_progress')">Mark in progress</button><button class="button outline" v-if="canUpdateThread(selectedThread)" @click="updateThreadStatus(selectedThread, 'resolved')">Resolve request</button><button class="button primary" :disabled="!replyDraft.trim()" @click="sendReply">Send reply</button></div></div>
            <p v-else class="resolved-note">This request is resolved. Start a new request if more help is needed.</p>
          </section>
          <section v-else-if="messagesAvailable" class="surface thread-list"><div v-if="loading" class="empty-state">Loading requests…</div><div v-else-if="!rows.length" class="empty-state">No requests yet. Start one to contact a responsible team.</div><button v-for="thread in rows" :key="thread.id" class="thread-row" @click="openThread(thread)"><span><b>{{ thread.subject }}</b><small>{{ thread.created_by_name }} · {{ roleLabels[thread.target_role] || thread.target_role }}</small></span><span class="status-pill" :class="`status-${thread.status}`">{{ thread.status.replace('_', ' ') }}</span><ChevronRight :size="16" /></button></section>
          <p class="message-disclaimer">Messages stay in the workspace; this feature does not send email or phone notifications.</p>
        </section>
        <template v-if="section === 'overview'"><section class="page-heading overview-heading"><div><p class="eyebrow">{{ configured ? connectionStatus === true ? 'WORKSPACE DATA' : 'CHECKING CONNECTION' : 'LOCAL DATA' }} <i></i> {{ new Intl.DateTimeFormat('en-KE', { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }).format(new Date()).toUpperCase() }}</p><h1>Good morning, {{ displayName }} <span class="wave">↗</span></h1><p class="heading-description">Here’s the pulse of your cooperative today.</p></div><button v-if="canWrite && canRead('members')" class="button primary" @click="select('members')"><Plus :size="16" />Add a member</button></section>
          <section class="metric-grid"><article class="metric-card"><div class="metric-top"><span>Active members</span><span class="metric-icon coral"><Users :size="17" /></span></div><div class="metric-value">{{ members.toLocaleString('en-KE') }}</div><div class="metric-foot"><span class="trend up"><ArrowUpRight :size="14" />8.2%</span><span>vs. last quarter</span></div><div class="spark coral-bars"><i v-for="(height, index) in [12,17,15,23,18,30,25,36,31,44,38,51,45,59,52,69]" :key="index" :style="{ height: `${height}%` }"></i></div></article><article class="metric-card"><div class="metric-top"><span>Member savings</span><span class="metric-icon green"><Banknote :size="17" /></span></div><div class="metric-value metric-money">{{ money(savings, true) }}</div><div class="metric-foot"><span class="trend up"><ArrowUpRight :size="14" />5.4%</span><span>this quarter</span></div><div class="spark green-bars"><i v-for="(height, index) in [18,24,21,33,28,38,34,47,40,54,49,61,58,72,65,81]" :key="index" :style="{ height: `${height}%` }"></i></div></article><article class="metric-card"><div class="metric-top"><span>Loan book</span><span class="metric-icon blue"><HandCoins :size="17" /></span></div><div class="metric-value metric-money">{{ money(loanBook, true) }}</div><div class="metric-foot"><span class="trend down"><ArrowDownRight :size="14" />2.1%</span><span>in arrears</span></div><div class="spark blue-bars"><i v-for="(height, index) in [60,53,62,48,55,42,49,36,45,31,39,28,34,22,29,18]" :key="index" :style="{ height: `${height}%` }"></i></div></article><article class="metric-card"><div class="metric-top"><span>Net surplus · YTD</span><span class="metric-icon yellow"><Activity :size="17" /></span></div><div class="metric-value metric-money">{{ money(surplus, true) }}</div><div class="metric-foot"><span class="trend up"><ArrowUpRight :size="14" />12.6%</span><span>vs. last year</span></div><div class="spark yellow-bars"><i v-for="(height, index) in [14,19,16,29,23,31,27,38,34,46,41,58,52,66,61,77]" :key="index" :style="{ height: `${height}%` }"></i></div></article></section>
          <section class="overview-grid"><article class="surface growth-panel"><div class="surface-heading"><div><p class="eyebrow">PERFORMANCE</p><h2>Co-operative growth</h2></div><button class="select-button">This year <ChevronDown :size="14" /></button></div><div class="growth-summary"><strong>+11.6%</strong><span>membership growth</span><span class="growth-legend"><i></i>Members</span></div><div class="chart-wrap"><div class="chart-y"><span>300</span><span>200</span><span>100</span><span>0</span></div><div class="chart"><div class="chart-grid"><i></i><i></i><i></i><i></i></div><svg viewBox="0 0 640 150" preserveAspectRatio="none" role="img" aria-label="Membership increased steadily this year"><defs><linearGradient id="area" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#df6e4d" stop-opacity=".2"/><stop offset="1" stop-color="#df6e4d" stop-opacity="0"/></linearGradient></defs><path d="M0 125 C55 119 62 110 110 112 S169 101 210 96 S267 99 320 79 S378 87 420 63 S482 67 525 48 S585 43 640 18 L640 150 L0 150Z" fill="url(#area)"/><path d="M0 125 C55 119 62 110 110 112 S169 101 210 96 S267 99 320 79 S378 87 420 63 S482 67 525 48 S585 43 640 18" fill="none" stroke="#d66d4e" stroke-width="3" stroke-linecap="round"/></svg></div></div><div class="chart-x"><span>Jan</span><span>Mar</span><span>May</span><span>Jul</span><span>Sep</span><span>Nov</span></div></article><article class="surface snapshot-panel"><div class="surface-heading"><div><p class="eyebrow">BALANCE SHEET</p><h2>Financial snapshot</h2></div><button class="icon-button" title="View full records" @click="select('finance')"><Ellipsis :size="18" /></button></div><div class="snapshot-list"><div><i class="dot teal"></i><span>Assets</span><b>{{ money(assets, true) }}</b></div><div><i class="dot blue-dot"></i><span>Debtors</span><b>{{ money(debtors, true) }}</b></div><div><i class="dot coral-dot"></i><span>Creditors</span><b>{{ money(creditors, true) }}</b></div><div><i class="dot yellow-dot"></i><span>Staff</span><b>{{ (records.employees || []).filter((row) => row.status === 'Active').length }} active</b></div></div><button class="text-link" @click="select('finance')">View financial records <ChevronRight :size="14" /></button></article></section>
          <section class="surface activity-panel">
            <div class="surface-heading"><div><p class="eyebrow">TODAY AT A GLANCE</p><h2>Operations overview</h2></div><span class="updated-label"><i></i>{{ !configured ? 'Local records' : connectionStatus === true ? 'Workspace records' : connectionStatus === false ? 'Connection issue' : 'Checking connection' }}</span></div>
            <div class="ops-grid">
              <button v-if="canRead('loan_applications')" @click="select('loan_applications')"><span class="ops-icon blue-bg"><HandCoins :size="17" /></span><span><b>{{ (records.loan_applications || []).filter((loan) => ['Disbursed', 'Current', 'In arrears', 'Cleared'].includes(loan.status)).length }} active loans</b><small>{{ (records.loan_applications || []).filter((loan) => servicingStatus(loan) === 'In arrears').length }} require follow-up</small></span><ChevronRight :size="16" /></button>
              <button v-if="canRead('cleaning')" @click="select('cleaning')"><span class="ops-icon green-bg"><Clock3 :size="17" /></span><span><b>{{ cleaningHours }} cleaning hours</b><small>{{ (records.cleaning_logs || []).length }} shift logs recorded</small></span><ChevronRight :size="16" /></button>
              <button v-if="canRead('management')" @click="select('management')"><span class="ops-icon yellow-bg"><ShieldCheck :size="17" /></span><span><b>{{ (records.employees || []).filter((row) => /management|board|committee/i.test(row.department || '')).length }} leaders</b><small>Management & governance</small></span><ChevronRight :size="16" /></button>
              <button v-if="canRead('asset_management')" @click="select('asset_management')"><span class="ops-icon green-bg"><BriefcaseBusiness :size="17" /></span><span><b>{{ money(managedAssetValue, true) }} managed asset value</b><small>Includes provisional valuations</small></span><ChevronRight :size="16" /></button>
            </div>
          </section>
        </template>
        <template v-else><section class="page-heading"><div><p class="eyebrow">{{ current.eyebrow }}</p><h1>{{ current.title }}</h1><p class="heading-description">{{ section === 'finance' ? 'Track income, expenditure, assets, debtors and creditors.' : section === 'asset_management' ? 'Track assets controlled by the SACCO, including the existing FoFo operation; this is not a company-formation register.' : section === 'fofo_cashflow' ? 'Record verified FoFo income and operating costs separately from the SACCO’s own cash.' : section === 'loan_applications' ? 'Move applications through review, accepted guarantees, approval and cash-checked disbursement.' : section === 'loan_products' ? 'Configure product-specific guarantee cover and limits; agree policy values before live use.' : section === 'cleaning' ? 'Keep facilities shifts and cleaning hours accountable.' : section === 'contacts' ? 'Keep your cooperative’s working relationships close at hand.' : 'Review and maintain Kitui Soko Sacco records.' }}</p></div><button v-if="canCreate && current.add" class="button primary" @click="createRecord"><Plus :size="16" />{{ current.add }}</button></section>
          <section v-if="section === 'finance'" class="finance-mini-grid"><article><span>Assets</span><b>{{ money(assets, true) }}</b></article><article><span>Debtors</span><b>{{ money(debtors, true) }}</b></article><article><span>Creditors</span><b>{{ money(creditors, true) }}</b></article><article><span>Net surplus</span><b>{{ money(surplus, true) }}</b></article></section>
          <section v-if="section === 'loan_applications' || section === 'loans'" class="finance-mini-grid"><article><span>Free guarantor savings pool</span><b>{{ money(guaranteeCapacity, true) }}</b></article><article><span>Accepted guarantee exposure</span><b>{{ money(guaranteedExposure, true) }}</b></article><article><span>Available cash across accounts</span><b>{{ money(availableCash, true) }}</b></article><article><span>Active product policies</span><b>{{ (records.loan_products || []).filter((item) => item.status === 'Active').length }}</b></article></section>
          <section v-if="section === 'fofo_cashflow'" class="finance-mini-grid"><article><span>Verified FoFo income</span><b>{{ money(fofoIncome, true) }}</b></article><article><span>Operating costs</span><b>{{ money(fofoExpenses, true) }}</b></article><article><span>Net operating cashflow</span><b>{{ money(fofoNet, true) }}</b></article><article><span>Operating location</span><b>Mombasa · Coast</b></article></section>
          <section v-if="section === 'asset_management'" class="cleaning-banner"><span class="ops-icon yellow-bg"><BriefcaseBusiness :size="18" /></span><span><b>FoFo is tracked as an existing managed operating asset</b><small>3D-printing operation · Mombasa / Coast · provisional KES 1.5m value pending formal valuation</small></span></section>
          <section v-if="section === 'liquidity'" class="finance-mini-grid"><article><span>Available cash</span><b>{{ money(availableCash, true) }}</b></article><article><span>Active accounts</span><b>{{ (records.cash_accounts || []).filter((item) => item.status === 'Active').length }}</b></article><article><span>Cash movements</span><b>{{ (records.cash_movements || []).length }}</b></article><article><span>Loan book balance</span><b>{{ money(loanBook, true) }}</b></article></section>
          <section v-if="section === 'access'" class="cleaning-banner"><span class="ops-icon green-bg"><ShieldCheck :size="18" /></span><span><b>Owner holds full access; roles are least-privilege</b><small>Managers, finance, credit, assets, HR/office and board roles are scoped. Role and account changes are enforced by access policies.</small></span></section>
          <section v-if="section === 'cleaning'" class="cleaning-banner"><span class="ops-icon green-bg"><Clock3 :size="18" /></span><span><b>{{ cleaningHours }} hours logged</b><small>Across {{ (records.cleaning_logs || []).length }} recorded shifts</small></span><span class="cleaning-note">Facility care, recorded</span></section>
          <section class="surface table-surface"><div class="table-toolbar"><div class="table-count"><b>{{ rows.length }}</b> {{ section === 'members' ? 'members' : section === 'loans' ? 'loans' : section === 'contacts' ? 'contacts' : 'records' }}</div><div class="table-actions"><label class="search-box"><Search :size="16" /><input v-model="query" type="search" placeholder="Search records" /></label><button class="button outline" @click="exportCsv"><Download :size="15" />Export</button></div></div><div class="table-scroll"><table><thead><tr><th v-for="[key, label] in current.cols" :key="key">{{ label }}</th><th></th></tr></thead><tbody><tr v-if="loading"><td :colspan="current.cols.length + 1" class="empty-state">Loading records…</td></tr><tr v-else-if="!rows.length"><td :colspan="current.cols.length + 1" class="empty-state">No matching records. Add one to get started.</td></tr><tr v-for="row in rows" v-else :key="row.id || row.user_id"><td v-for="[key] in current.cols" :key="key"><span v-if="key === 'name' || key === 'borrower'" class="table-person"><i>{{ String(row[key] || '?').split(' ').map((part) => part[0]).slice(0, 2).join('') }}</i><b>{{ cell(key, row[key]) }}</b></span><span v-else-if="key === 'status' || key === 'entry_type'" class="status-pill" :class="`status-${String(row[key]).toLowerCase().replaceAll(' ', '-')}`">{{ row[key] }}</span><template v-else>{{ cell(key, row[key]) }}</template></td><td class="row-actions"><button v-if="canEditRow(row)" class="icon-button" title="Edit record" @click="editRecord(row)"><Ellipsis :size="17" /></button><button v-if="canDeleteRow(row)" class="icon-button delete-action" title="Delete record" @click="remove(row)"><Trash2 :size="15" /></button></td></tr></tbody></table></div><footer class="table-footer"><span>Showing {{ rows.length }} records</span><span>{{ !configured ? 'Saved on this device' : connectionStatus === true ? 'Workspace synced' : 'Sync unavailable' }} <Check :size="14" /></span></footer></section></template>
      </div>
    </section>
    <div v-if="modal" class="modal-backdrop" @click.self="modal = false">
      <section class="record-modal" role="dialog" aria-modal="true">
        <header class="modal-heading">
          <div><p class="eyebrow">{{ editing ? 'UPDATE RECORD' : 'NEW RECORD' }}</p><h2>{{ editing ? section === 'attendance' ? editing.clock_out ? 'Attendance complete' : 'Clock out' : 'Edit record' : current.add }}</h2></div>
          <button class="icon-button" aria-label="Close dialog" @click="modal = false"><X :size="18" /></button>
        </header>
        <form @submit.prevent="save">
          <label v-for="[key, label, type, options] in formFields" :key="key" :class="{ 'wide-field': type === 'textarea' }">
            {{ label }}
            <select v-if="type === 'select'" v-model="form[key]" :required="fieldRequired(key)" :disabled="role === 'staff' && section === 'attendance'">
              <option v-if="!(section === 'access' && key === 'employee_id')" value="" disabled>Select {{ label.toLowerCase() }}</option>
              <option v-for="option in fieldOptions(key, options)" :key="typeof option === 'string' ? option : option.value" :value="typeof option === 'string' ? option : option.value">{{ typeof option === 'string' ? key === 'role' ? roleLabels[option] || option : option : option.label }}</option>
            </select>
            <textarea v-else-if="type === 'textarea'" v-model="form[key]" rows="4" maxlength="4000" :required="fieldRequired(key)" />
            <input v-else v-model="form[key]" :type="type" :min="type === 'number' ? 0 : undefined" :step="type === 'number' ? 'any' : undefined" :readonly="role === 'staff' && section === 'attendance' && key !== 'clock_out'" :required="fieldRequired(key)" />
          </label>
          <footer class="modal-actions">
            <button type="button" class="button outline" @click="modal = false">Cancel</button>
            <button class="button primary"><Check :size="16" />{{ editing ? section === 'attendance' && role === 'staff' ? 'Clock out' : 'Save changes' : 'Create record' }}</button>
          </footer>
        </form>
      </section>
    </div>
  </div>
</template>
