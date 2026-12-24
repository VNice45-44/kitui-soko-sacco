import { createClient } from '@supabase/supabase-js'
import { buildLoanSchedule } from './loanModel.js'

const url = import.meta.env.VITE_SUPABASE_URL
const anonKey = import.meta.env.VITE_SUPABASE_ANON_KEY
export const supabase = url && anonKey ? createClient(url, anonKey) : null

const demoData = {
  members: [
    { id: 'm1', name: 'Mary Nduku', member_no: 'KSS-0241', phone: '+254 712 458 930', shares: 240, savings: 186000, status: 'Active' },
    { id: 'm2', name: 'Peter Muli', member_no: 'KSS-0238', phone: '+254 722 630 184', shares: 180, savings: 142500, status: 'Active' },
    { id: 'm3', name: 'Agnes Mutuku', member_no: 'KSS-0235', phone: '+254 733 192 604', shares: 320, savings: 248000, status: 'Active' },
    { id: 'm4', name: 'David Kyalo', member_no: 'KSS-0230', phone: '+254 701 355 729', shares: 120, savings: 96000, status: 'Pending' },
    { id: 'm5', name: 'Rose Muthoni', member_no: 'KSS-0226', phone: '+254 710 447 203', shares: 200, savings: 154000, status: 'Active' },
    { id: 'm6', name: 'Samuel Kavita', member_no: 'KSS-0219', phone: '+254 728 990 356', shares: 160, savings: 128500, status: 'Active' },
  ],
  employees: [
    { id: 'e1', name: 'Robert Wanjama', role: 'General Manager', department: 'Management', phone: '+254 722 145 670', status: 'Active' },
    { id: 'e2', name: 'Daniel Muthama', role: 'Credit Officer', department: 'Lending', phone: '+254 713 640 882', status: 'Active' },
    { id: 'e3', name: 'Beatrice Kavindu', role: 'Member Services', department: 'Operations', phone: '+254 729 443 108', status: 'Active' },
    { id: 'e4', name: 'Peter Munyao', role: 'Board Chairperson', department: 'Board', phone: '+254 721 903 326', status: 'Active' },
    { id: 'e5', name: 'Lucy Kilonzo', role: 'Facilities attendant', department: 'Facilities', phone: '+254 701 584 219', status: 'Active' },
  ],
  loans: [
    { id: 'l1', borrower: 'Mary Nduku', member_no: 'KSS-0241', loan_type: 'Development', principal: 450000, balance: 328000, due_date: '2027-01-15', status: 'Current' },
    { id: 'l2', borrower: 'Agnes Mutuku', member_no: 'KSS-0235', loan_type: 'School fees', principal: 180000, balance: 92000, due_date: '2026-12-19', status: 'Current' },
    { id: 'l3', borrower: 'Samuel Kavita', member_no: 'KSS-0219', loan_type: 'Emergency', principal: 75000, balance: 48500, due_date: '2026-12-02', status: 'In arrears' },
    { id: 'l4', borrower: 'Rose Muthoni', member_no: 'KSS-0226', loan_type: 'Agribusiness', principal: 320000, balance: 210000, due_date: '2027-01-08', status: 'Current' },
  ],
  financial_entries: [
    { id: 'f1', entry_type: 'Income', description: 'Loan interest collected', category: 'Interest', amount: 285000, date: '2026-12-05', counterparty: 'Member repayments' },
    { id: 'f2', entry_type: 'Expense', description: 'Staff salaries', category: 'Payroll', amount: 164000, date: '2026-12-03', counterparty: 'December payroll' },
    { id: 'f3', entry_type: 'Asset', description: 'Office building', category: 'Property', amount: 8600000, date: '2024-06-01', counterparty: 'Kitui town' },
    { id: 'f4', entry_type: 'Debtor', description: 'Outstanding member loans', category: 'Receivable', amount: 1245000, date: '2026-12-01', counterparty: 'Loan portfolio' },
    { id: 'f5', entry_type: 'Creditor', description: 'Co-op Bank facility', category: 'Borrowing', amount: 680000, date: '2026-11-30', counterparty: 'Co-operative Bank' },
    { id: 'f6', entry_type: 'Income', description: 'Member registration fees', category: 'Fees', amount: 42000, date: '2026-12-02', counterparty: 'New members' },
  ],
  cleaning_logs: [
    { id: 'c1', employee: 'Lucy Kilonzo', area: 'Member service hall', hours: 2, date: '2026-12-07', status: 'Complete' },
    { id: 'c2', employee: 'Lucy Kilonzo', area: 'Board room', hours: 1.5, date: '2026-12-07', status: 'Complete' },
    { id: 'c3', employee: 'Peter Munyao', area: 'Front entrance', hours: 1, date: '2026-12-06', status: 'Complete' },
  ],
  contacts: [
    { id: 'a1', name: 'Grace Nzioki', organization: 'Co-operative Bank', category: 'Bank', phone: '+254 722 400 510', email: 'grace.nzioki@example.co.ke', location: 'Kitui Town' },
    { id: 'a2', name: 'Moses Kyalo', organization: 'Kitui County Co-operative Office', category: 'Government', phone: '+254 720 380 712', email: 'm.kyalo@example.go.ke', location: 'Kitui' },
    { id: 'a3', name: 'Faith Mutinda', organization: 'Eastern Office Supplies', category: 'Supplier', phone: '+254 733 625 109', email: 'orders@example.co.ke', location: 'Kitui Town' },
    { id: 'a4', name: 'John Muli', organization: 'Mbitini Farmers Co-operative', category: 'Co-operative', phone: '+254 710 840 622', email: 'info@example.co.ke', location: 'Mbitini' },
  ],
  managed_units: [
    { id: 'u1', name: 'FoFo', unit_type: 'Existing operating business', location: 'Mombasa, Coast', status: 'Active', notes: 'Existing 3D-printing operation managed as a SACCO asset and operating unit; not a new company.' },
  ],
  assets: [
    { id: 'as1', name: 'FoFo 3D printing operation', asset_type: 'Operating unit', managed_unit: 'FoFo', location: 'Mombasa, Coast', purchase_cost: 0, current_value: 1500000, status: 'Under valuation' },
  ],
  unit_cashflows: [],
  loan_products: [],
  loan_applications: [],
  guarantees: [],
  loan_installments: [],
  loan_repayments: [],
  loan_repayment_reversals: [],
  savings_transactions: [],
  cash_accounts: [
    { id: 'ca1', name: 'SACCO operating cash', account_type: 'Bank', opening_balance: 0, status: 'Active' },
  ],
  cash_movements: [],
  attendance: [],
  attendance_corrections: [],
  attendance_review_settings: [{ id: 1, missed_shift_threshold: 4, rolling_days: 30 }],
  staff_expenses: [],
  staff_profiles: [
    { user_id: 'demo-owner', email: 'owner@kitui-soko.demo', full_name: 'SACCO Owner', role: 'owner', status: 'active' },
    { user_id: 'demo-credit', email: 'credit@kitui-soko.demo', full_name: 'Credit Officer', role: 'credit_officer', status: 'active' },
    { user_id: 'demo-finance', email: 'finance@kitui-soko.demo', full_name: 'Finance Officer', role: 'finance_officer', status: 'active' },
  ],
}

const storageKey = 'kitui-soko-sacco-demo-v1'

function readLocal() {
  const saved = localStorage.getItem(storageKey)
  if (saved) {
    const data = JSON.parse(saved)
    for (const [table, rows] of Object.entries(demoData)) {
      if (!Array.isArray(data[table])) data[table] = structuredClone(rows)
    }
    if (!data.opening_savings_migrated) {
      data.savings_transactions ||= []
      for (const member of data.members || []) {
        const reference = `OPENING:${member.member_no}`
        if (Number(member.savings || 0) > 0 && !data.savings_transactions.some((item) => item.reference === reference)) {
          data.savings_transactions.push({ id: crypto.randomUUID(), member_no: member.member_no, transaction_type: 'Opening balance', direction: 'In', amount: Number(member.savings), date: '2026-12-24', reference, description: 'Opening balance carried into the auditable savings ledger.' })
        }
      }
      data.opening_savings_migrated = true
    }
    for (const attendance of data.attendance || []) {
      if (!attendance.employee_id) {
        const matches = (data.employees || []).filter((employee) => employee.name.trim().toLowerCase() === String(attendance.employee || '').trim().toLowerCase())
        if (matches.length === 1) attendance.employee_id = matches[0].id
      }
    }
    const fofoAsset = (data.assets || []).find((asset) => asset.id === 'as1' && asset.name === 'FoFo 3D printing operation' && Number(asset.current_value) === 0)
    if (fofoAsset) fofoAsset.current_value = 1500000
    writeLocal(data)
    return data
  }
  localStorage.setItem(storageKey, JSON.stringify(demoData))
  return structuredClone(demoData)
}

function writeLocal(data) {
  localStorage.setItem(storageKey, JSON.stringify(data))
}

export async function getRecords(table) {
  if (supabase) {
    const { data, error } = await supabase.from(table).select('*').order('created_at', { ascending: false })
    if (error) throw error
    return data || []
  }
  return readLocal()[table] || []
}

export async function saveRecord(table, record) {
  if (supabase) {
    if (!record.id && ['loan_repayments', 'savings_transactions'].includes(table)) {
      const { data: existing, error: lookupError } = await supabase.from(table).select('*').eq('reference', record.reference).maybeSingle()
      if (lookupError) throw lookupError
      if (existing) {
        const sameRequest = table === 'loan_repayments'
          ? existing.loan_reference === record.loan_reference && String(existing.borrower).trim().toLowerCase() === String(record.borrower).trim().toLowerCase() && Number(existing.amount) === Number(record.amount) && existing.date === record.date
          : existing.member_no === record.member_no && existing.transaction_type === record.transaction_type && existing.direction === record.direction && Number(existing.amount) === Number(record.amount) && existing.date === record.date
        if (sameRequest) return
        throw new Error('This transaction reference is already used for a different transaction.')
      }
    }
    const query = record.id || (table === 'staff_profiles' && record.user_id)
      ? supabase.from(table).update(record).eq(table === 'staff_profiles' ? 'user_id' : 'id', table === 'staff_profiles' ? record.user_id : record.id)
      : supabase.from(table).insert(record)
    const { error } = await query
    if (error) throw error
    return
  }
  const data = readLocal()
  const rows = data[table] || []
  const key = table === 'staff_profiles' ? 'user_id' : 'id'
  const next = { ...record, [key]: record[key] || crypto.randomUUID() }
  const index = rows.findIndex((row) => row[key] === next[key])
  const previous = index < 0 ? null : rows[index]

  if (!record.id && ['loan_repayments', 'savings_transactions'].includes(table)) {
    const existing = rows.find((item) => item.reference === next.reference)
    if (existing) {
      const sameRequest = table === 'loan_repayments'
        ? existing.loan_reference === next.loan_reference && String(existing.borrower).trim().toLowerCase() === String(next.borrower).trim().toLowerCase() && Number(existing.amount) === Number(next.amount) && existing.date === next.date
        : existing.member_no === next.member_no && existing.transaction_type === next.transaction_type && existing.direction === next.direction && Number(existing.amount) === Number(next.amount) && existing.date === next.date
      if (sameRequest) return
      throw new Error('This transaction reference is already used for a different transaction.')
    }
  }

  if ((table === 'cash_movements' || table === 'loan_repayments' || table === 'unit_cashflows') && previous) throw new Error('This financial record is append-only; post a correcting entry instead.')
  if (table === 'loan_installments') throw new Error('Repayment schedules are system-managed.')
  if (table === 'cash_accounts' && previous) {
    const movements = (data.cash_movements || []).filter((item) => item.account_name === previous.name)
    if (movements.length && (next.name !== previous.name || Number(next.opening_balance) !== Number(previous.opening_balance))) throw new Error('Cash account name and opening balance cannot be changed after movements are posted.')
    const balance = Number(previous.opening_balance || 0) + movements.reduce((sum, item) => sum + (item.direction === 'In' ? 1 : -1) * Number(item.amount || 0), 0)
    if (next.status === 'Inactive' && balance !== 0) throw new Error('Cash account cannot be deactivated while it has a non-zero balance.')
  }

  if (table === 'cash_movements') {
    if (Number(next.amount) <= 0) throw new Error('Cash movement amount must be greater than zero.')
    const account = (data.cash_accounts || []).find((item) => item.name === next.account_name && item.status === 'Active')
    if (!account) throw new Error('Select an active cash account.')
    const movements = (data.cash_movements || []).filter((item) => item.account_name === account.name)
    const balance = Number(account.opening_balance || 0) + movements.reduce((sum, item) => sum + (item.direction === 'In' ? 1 : -1) * Number(item.amount || 0), 0)
    if (next.direction === 'Out' && Number(next.amount) > balance) throw new Error(`Insufficient cash in account: KES ${balance.toLocaleString('en-KE')} available.`)
  }

  if (table === 'unit_cashflows') {
    if (Number(next.amount) <= 0) throw new Error('FoFo cashflow amount must be greater than zero.')
    const account = (data.cash_accounts || []).find((item) => item.name === next.account_name && item.status === 'Active')
    if (!account) throw new Error('Select an active cash account for the FoFo cashflow.')
    const movements = (data.cash_movements || []).filter((item) => item.account_name === account.name)
    const balance = Number(account.opening_balance || 0) + movements.reduce((sum, item) => sum + (item.direction === 'In' ? 1 : -1) * Number(item.amount || 0), 0)
    if (next.flow_type === 'Expense' && Number(next.amount) > balance) throw new Error(`Insufficient cash in account: KES ${balance.toLocaleString('en-KE')} available.`)
    data.cash_movements ||= []
    data.cash_movements.unshift({ id: crypto.randomUUID(), account_name: account.name, direction: next.flow_type === 'Income' ? 'In' : 'Out', category: `FoFo · ${next.category}`, description: next.description, amount: Number(next.amount), date: next.date, reference: `FoFo:${next.reference || next.id}` })
  }

  if (table === 'members' && previous) {
    if ('savings' in next && Number(next.savings) !== Number(previous.savings)) throw new Error('Member savings are ledger-derived; post a savings transaction instead.')
    next.savings = Number(previous.savings || 0)
    const committed = (data.guarantees || []).filter((item) => item.member_no === next.member_no && ['Accepted', 'Called'].includes(item.status)).reduce((sum, item) => sum + Number(item.amount || 0), 0)
    if (Number(next.savings) < committed) throw new Error('Member savings cannot be reduced below accepted guarantee commitments.')
    if (next.status !== 'Active' && committed > 0) throw new Error('A guarantor cannot become inactive while guaranteeing an unsettled loan.')
  }

  if (table === 'members' && !previous) next.savings = 0

  if (table === 'savings_transactions') {
    if (previous) throw new Error('Savings transactions are append-only; post a correcting transaction instead.')
    if (!next.reference?.trim()) throw new Error('A unique transaction reference is required.')
    if ((data.savings_transactions || []).some((item) => item.reference === next.reference)) throw new Error('This savings transaction reference has already been posted.')
    const member = (data.members || []).find((item) => item.member_no === next.member_no)
    if (!member) throw new Error('Savings transaction must reference a registered member.')
    if (!['Deposit', 'Withdrawal', 'Adjustment', 'Opening balance', 'Loan overpayment'].includes(next.transaction_type)) throw new Error('Select a supported savings transaction type.')
    if (!['In', 'Out'].includes(next.direction)) throw new Error('Select whether the transaction adds to or withdraws from savings.')
    if (Number(next.amount) <= 0) throw new Error('Savings transaction amount must be greater than zero.')
    const committed = (data.guarantees || []).filter((item) => item.member_no === next.member_no && ['Accepted', 'Called'].includes(item.status)).reduce((sum, item) => sum + Number(item.amount || 0), 0)
    if (next.direction === 'Out' && Number(next.amount) > Number(member.savings || 0) - committed) throw new Error('Withdrawal would reduce available savings below active guarantor commitments.')
    member.savings = Number(member.savings || 0) + (next.direction === 'In' ? 1 : -1) * Number(next.amount)
  }

  if (table === 'guarantees') {
    const application = (data.loan_applications || []).find((item) => item.loan_reference === next.loan_reference)
    const member = (data.members || []).find((item) => item.member_no === next.member_no && item.status === 'Active')
    if (!application) throw new Error('Guarantee must reference an existing loan application.')
    if (!member) throw new Error('Guarantor must be an active SACCO member.')
    if (String(next.guarantor).trim().toLowerCase() !== member.name.trim().toLowerCase()) throw new Error('Guarantor name must match the member register.')
    if (next.member_no === application.member_no || next.borrower_member_no !== application.member_no) throw new Error('Borrower cannot guarantee their own loan; verify the borrower member number.')
    const loan = (data.loan_applications || []).find((item) => item.loan_reference === next.loan_reference)
    if (next.status === 'Called' && !(data.loan_installments || []).some((item) => item.loan_reference === next.loan_reference && item.due_date < new Date().toISOString().slice(0, 10) && (Number(item.principal_paid) < Number(item.principal_due) || Number(item.interest_paid) < Number(item.interest_due)))) throw new Error('A guarantee can only be called for an overdue loan.')
    if (next.status === 'Released' && loan.status !== 'Cleared') throw new Error('A guarantee can only be released after the loan is cleared.')
    if (previous && ['Accepted', 'Called'].includes(previous.status) && !['Accepted', 'Called', 'Released'].includes(next.status)) throw new Error('Accepted guarantee cannot be withdrawn before the loan is cleared.')
    const committed = (data.guarantees || []).filter((item) => item.member_no === next.member_no && ['Accepted', 'Called'].includes(item.status) && item.id !== next.id).reduce((sum, item) => sum + Number(item.amount || 0), 0)
    if (['Accepted', 'Called'].includes(next.status) && committed + Number(next.amount) > Number(member.savings)) throw new Error('Guarantee exceeds the member’s uncommitted savings.')
    if (['Approved', 'Disbursed', 'Current', 'In arrears'].includes(loan.status)) {
      const product = (data.loan_products || []).find((item) => item.name === loan.product_name)
      let covered = (data.guarantees || []).filter((item) => item.loan_reference === next.loan_reference && ['Accepted', 'Called'].includes(item.status) && item.id !== next.id).reduce((sum, item) => sum + Number(item.amount || 0), 0)
      if (['Accepted', 'Called'].includes(next.status)) covered += Number(next.amount)
      if (covered < Number(loan.principal) * Number(product?.guarantor_coverage_ratio || 0)) throw new Error('Accepted guarantee coverage cannot be reduced below the product requirement.')
    }
  }

  if (table === 'loan_applications' && next.status === 'Disbursed' && previous?.status !== 'Disbursed') {
    const product = (data.loan_products || []).find((item) => item.name === next.product_name && item.status === 'Active')
    if (!product) throw new Error('An active loan product is required before disbursement.')
    if (Number(next.principal) > Number(product.max_amount) || Number(next.term_months) > Number(product.term_months)) throw new Error('Requested amount or term exceeds the active loan product limit.')
    const secured = (data.guarantees || []).filter((item) => item.loan_reference === next.loan_reference && ['Accepted', 'Called'].includes(item.status)).reduce((sum, item) => sum + Number(item.amount || 0), 0)
    if (secured < Number(next.principal) * Number(product.guarantor_coverage_ratio)) throw new Error('Accepted guarantees do not meet the loan product coverage requirement.')
    const account = (data.cash_accounts || []).find((item) => item.name === next.cash_account && item.status === 'Active')
    if (!account) throw new Error('Select an active cash account before disbursement.')
    const movements = (data.cash_movements || []).filter((item) => item.account_name === account.name)
    const balance = Number(account.opening_balance || 0) + movements.reduce((sum, item) => sum + (item.direction === 'In' ? 1 : -1) * Number(item.amount || 0), 0)
    if (Number(next.principal) > balance) throw new Error(`Insufficient cash in account: KES ${balance.toLocaleString('en-KE')} available.`)
    next.disbursed_at ||= new Date().toISOString()
    data.cash_movements ||= []
    data.cash_movements.unshift({ id: crypto.randomUUID(), account_name: account.name, direction: 'Out', category: 'Loan disbursement', description: `Disbursement for ${next.loan_reference}`, amount: Number(next.principal), date: new Date().toISOString().slice(0, 10), reference: next.loan_reference })
    data.loan_installments ||= []
    data.loan_installments.push(...buildLoanSchedule(next, product).map((installment) => ({ ...installment, id: crypto.randomUUID() })))
  }

  if (table === 'loan_applications') {
    if (previous && ['Disbursed', 'Current', 'In arrears', 'Cleared'].includes(previous.status)) throw new Error('Loan servicing status is system-managed after disbursement.')
    if (!previous && !['Draft', 'Submitted'].includes(next.status)) throw new Error('New applications must start as Draft or Submitted.')
    const transitions = { Draft: ['Draft', 'Submitted', 'Rejected'], Submitted: ['Under review', 'Rejected'], 'Under review': ['Approved', 'Rejected'], Approved: ['Disbursed'] }
    if (previous && !transitions[previous.status]?.includes(next.status)) throw new Error(`Invalid loan application transition from ${previous.status} to ${next.status}.`)
    if (!next.loan_reference || !next.first_due_date) throw new Error('Loan reference and first repayment due date are required.')
    if (Number(next.principal) <= 0 || Number(next.term_months) <= 0) throw new Error('Loan principal and term must be greater than zero.')
    const borrower = (data.members || []).find((item) => item.member_no === next.member_no && item.status === 'Active')
    if (!borrower || borrower.name.trim().toLowerCase() !== String(next.borrower).trim().toLowerCase()) throw new Error('Loan borrower must be an active member with a matching registered name.')
    const product = (data.loan_products || []).find((item) => item.name === next.product_name && item.status === 'Active')
    if (!product || Number(next.principal) > Number(product.max_amount) || Number(next.term_months) > Number(product.term_months)) throw new Error('Loan request must fit an active product’s principal and term limits.')
    if (next.first_due_date < new Date().toISOString().slice(0, 10) && next.status === 'Disbursed') throw new Error('First repayment date must not be in the past at disbursement.')
    if (['Approved', 'Disbursed'].includes(next.status)) {
      const product = (data.loan_products || []).find((item) => item.name === next.product_name && item.status === 'Active')
      const covered = (data.guarantees || []).filter((item) => item.loan_reference === next.loan_reference && ['Accepted', 'Called'].includes(item.status)).reduce((sum, item) => sum + Number(item.amount || 0), 0)
      if (covered < Number(next.principal) * Number(product?.guarantor_coverage_ratio || 0)) throw new Error('Accepted guarantees do not meet the loan product coverage requirement.')
    }
  }

  if (table === 'loan_products') {
    if (Number(next.guarantor_coverage_ratio) <= 0 || Number(next.max_amount) <= 0 || Number(next.term_months) <= 0 || Number(next.interest_rate) < 0) throw new Error('Loan product ratios, amount, term and interest rate are invalid.')
    if (!['flat', 'reducing_balance', 'none'].includes(next.interest_method) || !['monthly', 'fortnightly', 'weekly'].includes(next.repayment_frequency)) throw new Error('Select a supported interest method and repayment frequency.')
    if (next.interest_method === 'none' && Number(next.interest_rate) !== 0) throw new Error('No-interest products must have a 0% rate.')
  }

  if (table === 'attendance_review_settings') {
    if (!Number.isInteger(Number(next.missed_shift_threshold)) || Number(next.missed_shift_threshold) < 1 || Number(next.missed_shift_threshold) > 30 || !Number.isInteger(Number(next.rolling_days)) || Number(next.rolling_days) < 1 || Number(next.rolling_days) > 365) throw new Error('Review thresholds must be between 1–30 shifts and 1–365 days.')
  }

  if (!previous && ['loan_repayments', 'savings_transactions'].includes(table)) next.created_at ||= new Date().toISOString()

  if (table === 'loan_repayment_reversals') {
    const repayment = (data.loan_repayments || []).find((item) => item.id === next.repayment_id)
    if (!repayment) throw new Error('Select an existing posted repayment.')
    if (!next.reason?.trim()) throw new Error('A reason is required for a repayment reversal.')
    next.created_at ||= new Date().toISOString()
    if (!previous) {
      if (next.status !== 'Pending' || (data.loan_repayment_reversals || []).some((item) => item.repayment_id === next.repayment_id && item.status !== 'Rejected')) throw new Error('This repayment already has an active reversal request or the request did not start as pending.')
      next.loan_reference = repayment.loan_reference
      next.requested_by = 'local-demo'
    } else {
      if (previous.status !== 'Pending' || !['Approved', 'Rejected'].includes(next.status) || previous.reason !== next.reason || previous.repayment_id !== next.repayment_id) throw new Error('Only a pending reversal request may receive an approval decision.')
      if (next.status === 'Approved') {
        const loan = (data.loan_applications || []).find((item) => item.loan_reference === repayment.loan_reference)
        if (!loan) throw new Error('The loan application for this repayment is missing.')
        const laterActive = (data.loan_repayments || []).some((item) => item.loan_reference === repayment.loan_reference && item.created_at > repayment.created_at && !(data.loan_repayment_reversals || []).some((reversal) => reversal.repayment_id === item.id && reversal.status === 'Approved'))
        if (laterActive) throw new Error('Reverse repayments in reverse posting order; a newer payment is still active.')
        if ((data.guarantees || []).some((item) => item.loan_reference === repayment.loan_reference && item.status === 'Released')) throw new Error('A repayment cannot be reversed after its loan guarantees have been released.')
        const cashAccount = (data.cash_accounts || []).find((item) => item.name === loan?.cash_account)
        const movements = (data.cash_movements || []).filter((item) => item.account_name === loan?.cash_account)
        const balance = Number(cashAccount?.opening_balance || 0) + movements.reduce((sum, item) => sum + (item.direction === 'In' ? 1 : -1) * Number(item.amount || 0), 0)
        if (!cashAccount || Number(repayment.amount) > balance) throw new Error(`Insufficient cash to reverse this repayment; KES ${balance.toLocaleString('en-KE')} is available.`)
        if (Number(repayment.overpayment_to_savings || 0) > 0) {
          const member = (data.members || []).find((item) => item.member_no === loan.member_no)
          const committed = (data.guarantees || []).filter((item) => item.member_no === loan.member_no && ['Accepted', 'Called'].includes(item.status)).reduce((sum, item) => sum + Number(item.amount || 0), 0)
          if (!member || Number(repayment.overpayment_to_savings) > Number(member.savings || 0) - committed) throw new Error('The repayment excess is no longer available in savings to reverse without breaching guarantee commitments.')
          member.savings = Number(member.savings) - Number(repayment.overpayment_to_savings)
          data.savings_transactions ||= []
          data.savings_transactions.unshift({ id: crypto.randomUUID(), member_no: member.member_no, transaction_type: 'Adjustment', direction: 'Out', amount: Number(repayment.overpayment_to_savings), date: new Date().toISOString().slice(0, 10), reference: `REVERSAL:${next.id}:SAVINGS`, description: `Reverse excess savings credit from repayment ${repayment.reference}`, created_at: new Date().toISOString() })
        }
        data.cash_movements ||= []
        data.cash_movements.unshift({ id: crypto.randomUUID(), account_name: loan.cash_account, direction: 'Out', category: 'Loan repayment reversal', description: `Reversal for repayment ${repayment.reference}`, amount: Number(repayment.amount), date: new Date().toISOString().slice(0, 10), reference: `REVERSAL:${next.id}` })
        const installments = (data.loan_installments || []).filter((item) => item.loan_reference === repayment.loan_reference).sort((a, b) => a.installment_no - b.installment_no)
        installments.forEach((item) => { item.principal_paid = 0; item.interest_paid = 0; item.status = 'Due' })
        const product = (data.loan_products || []).find((item) => item.name === loan.product_name)
        const payments = (data.loan_repayments || []).filter((item) => item.loan_reference === repayment.loan_reference && item.id !== repayment.id && !(data.loan_repayment_reversals || []).some((reversal) => reversal.repayment_id === item.id && reversal.status === 'Approved')).sort((a, b) => String(a.created_at).localeCompare(String(b.created_at)))
        for (const payment of payments) {
          let remaining = Number(payment.amount)
          for (const installment of installments) {
            if (installment.due_date > payment.date && !product?.allow_advance_payments) break
            const interest = Math.min(remaining, Number(installment.interest_due) - Number(installment.interest_paid))
            remaining -= interest
            const principal = Math.min(remaining, Number(installment.principal_due) - Number(installment.principal_paid))
            remaining -= principal
            installment.interest_paid += interest
            installment.principal_paid += principal
            if (interest || principal) installment.status = installment.interest_paid === Number(installment.interest_due) && installment.principal_paid === Number(installment.principal_due) ? 'Paid' : 'Partial'
            if (!remaining) break
          }
        }
        const unpaid = installments.filter((item) => Number(item.principal_paid) < Number(item.principal_due) || Number(item.interest_paid) < Number(item.interest_due))
        loan.status = unpaid.length === 0 ? 'Cleared' : unpaid.some((item) => item.due_date < new Date().toISOString().slice(0, 10)) ? 'In arrears' : 'Current'
        next.approved_by = 'local-demo'
        next.approved_at = new Date().toISOString()
      } else {
        next.approved_by = 'local-demo'
        next.approved_at = new Date().toISOString()
      }
    }
  }

  if (table === 'loan_repayments') {
    if (Number(next.amount) <= 0) throw new Error('Repayment amount must be greater than zero.')
    if (!next.reference?.trim()) throw new Error('A unique receipt or transaction reference is required.')
    if ((data.loan_repayments || []).some((item) => item.reference === next.reference)) throw new Error('This repayment reference has already been posted.')
    const application = (data.loan_applications || []).find((item) => item.loan_reference === next.loan_reference && ['Disbursed', 'Current', 'In arrears', 'Cleared'].includes(item.status))
    if (!application || String(next.borrower).trim().toLowerCase() !== application.borrower.trim().toLowerCase()) throw new Error('Repayment requires a disbursed loan application and the matching borrower.')
    const installments = (data.loan_installments || []).filter((item) => item.loan_reference === next.loan_reference).sort((a, b) => a.installment_no - b.installment_no)
    if (!installments.length) throw new Error('A repayment schedule must exist before a payment can be posted.')
    const product = (data.loan_products || []).find((item) => item.name === application.product_name)
    if (!product) throw new Error('The loan product policy is missing; repayment cannot be allocated.')
    let remaining = Number(next.amount)
    let principalPaid = 0
    let interestPaid = 0
    for (const installment of installments) {
      if (installment.due_date > next.date && !product.allow_advance_payments) break
      const interestDue = Math.min(remaining, Number(installment.interest_due) - Number(installment.interest_paid))
      remaining -= interestDue
      interestPaid += interestDue
      const principalDue = Math.min(remaining, Number(installment.principal_due) - Number(installment.principal_paid))
      remaining -= principalDue
      principalPaid += principalDue
      installment.principal_paid = Number(installment.principal_paid) + principalDue
      installment.interest_paid = Number(installment.interest_paid) + interestDue
      if (principalDue || interestDue) installment.status = installment.principal_paid === Number(installment.principal_due) && installment.interest_paid === Number(installment.interest_due) ? 'Paid' : 'Partial'
      if (!remaining) break
    }
    next.principal_paid = principalPaid
    next.interest_paid = interestPaid
    next.overpayment_to_savings = remaining
    const unpaid = installments.filter((item) => Number(item.principal_due) > Number(item.principal_paid) || Number(item.interest_due) > Number(item.interest_paid))
    application.status = unpaid.length === 0 ? 'Cleared' : unpaid.some((item) => item.due_date < new Date().toISOString().slice(0, 10)) ? 'In arrears' : 'Current'
    data.cash_movements ||= []
    data.cash_movements.unshift({ id: crypto.randomUUID(), account_name: application.cash_account, direction: 'In', category: 'Loan repayment', description: `Repayment for ${next.loan_reference}`, amount: Number(next.amount), date: next.date, reference: next.reference })
    if (remaining > 0) {
      const member = (data.members || []).find((item) => item.member_no === application.member_no)
      if (!member) throw new Error('Borrower member record is missing; excess payment cannot be posted to savings.')
      data.savings_transactions ||= []
      data.savings_transactions.unshift({ id: crypto.randomUUID(), member_no: member.member_no, transaction_type: 'Loan overpayment', direction: 'In', amount: remaining, date: next.date, reference: `${next.reference}:SAVINGS`, description: `Excess from loan repayment ${next.reference}` })
      member.savings = Number(member.savings || 0) + remaining
    }
  }

  if (table === 'attendance' && previous && next.correction_reason?.trim()) {
    data.attendance_corrections ||= []
    data.attendance_corrections.unshift({
      id: crypto.randomUUID(),
      attendance_id: next.id,
      corrected_by: 'local-demo',
      reason: next.correction_reason.trim(),
      before_state: structuredClone(previous),
      after_state: structuredClone(next),
      created_at: new Date().toISOString(),
    })
  }

  if (index < 0) rows.unshift(next)
  else rows[index] = next
  data[table] = rows
  writeLocal(data)
}

export async function deleteRecord(table, id) {
  if (['cash_movements', 'loan_repayments', 'loan_installments', 'unit_cashflows'].includes(table)) throw new Error('This financial record is system-managed or append-only.')
  if (table === 'savings_transactions' || table === 'loan_repayment_reversals') throw new Error('This audit record cannot be deleted.')
  if (supabase) {
    const { error } = await supabase.from(table).delete().eq('id', id)
    if (error) throw error
    return
  }
  const data = readLocal()
  if (table === 'members' && (data.savings_transactions || []).some((transaction) => transaction.member_no === (data.members || []).find((row) => row.id === id)?.member_no)) throw new Error('Member cannot be deleted while a savings ledger history exists.')
  if (table === 'cash_accounts' && (data.cash_movements || []).some((item) => item.account_name === (data.cash_accounts || []).find((row) => row.id === id)?.name)) throw new Error('Cash account cannot be deleted while it has movements.')
  if (table === 'members' && (data.guarantees || []).some((item) => ['Accepted', 'Called'].includes(item.status) && item.member_no === (data.members || []).find((row) => row.id === id)?.member_no)) throw new Error('Member cannot be deleted while guaranteeing an unsettled loan.')
  if (table === 'loan_applications') {
    const reference = (data.loan_applications || []).find((item) => item.id === id)?.loan_reference
    if (['guarantees', 'loan_installments', 'loan_repayments'].some((related) => (data[related] || []).some((item) => item.loan_reference === reference))) throw new Error('Loan application cannot be deleted while it has related credit records.')
  }
  if (table === 'loan_products' && (data.loan_applications || []).some((item) => item.product_name === (data.loan_products || []).find((row) => row.id === id)?.name)) throw new Error('Loan product cannot be deleted while applications use it.')
  if (table === 'guarantees') {
    const guarantee = (data.guarantees || []).find((item) => item.id === id)
    const loan = (data.loan_applications || []).find((item) => item.loan_reference === guarantee?.loan_reference)
    if (guarantee && ['Accepted', 'Called'].includes(guarantee.status) && loan?.status !== 'Cleared') throw new Error('Accepted guarantee cannot be deleted before the loan is cleared.')
  }
  data[table] = (data[table] || []).filter((row) => row.id !== id)
  writeLocal(data)
}

export function subscribeToAuth(callback) {
  return supabase?.auth.onAuthStateChange((_event, session) => callback(session))
}