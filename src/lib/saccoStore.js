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
    { id: 'as1', name: 'FoFo 3D printing operation', asset_type: 'Operating unit', managed_unit: 'FoFo', location: 'Mombasa, Coast', purchase_cost: 0, current_value: 0, status: 'Under valuation' },
  ],
  unit_cashflows: [],
  loan_products: [],
  loan_applications: [],
  guarantees: [],
  loan_installments: [],
  loan_repayments: [],
  cash_accounts: [
    { id: 'ca1', name: 'SACCO operating cash', account_type: 'Bank', opening_balance: 0, status: 'Active' },
  ],
  cash_movements: [],
  attendance: [],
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
    const committed = (data.guarantees || []).filter((item) => item.member_no === next.member_no && ['Accepted', 'Called'].includes(item.status)).reduce((sum, item) => sum + Number(item.amount || 0), 0)
    if (Number(next.savings) < committed) throw new Error('Member savings cannot be reduced below accepted guarantee commitments.')
    if (next.status !== 'Active' && committed > 0) throw new Error('A guarantor cannot become inactive while guaranteeing an unsettled loan.')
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

  if (table === 'loan_repayments') {
    if (Number(next.amount) <= 0) throw new Error('Repayment amount must be greater than zero.')
    if (Number(next.amount) !== Number(next.principal_paid) + Number(next.interest_paid)) throw new Error('Repayment amount must equal principal plus interest allocations.')
    const application = (data.loan_applications || []).find((item) => item.loan_reference === next.loan_reference && ['Disbursed', 'Current', 'In arrears'].includes(item.status))
    if (!application || String(next.borrower).trim().toLowerCase() !== application.borrower.trim().toLowerCase()) throw new Error('Repayment requires a disbursed loan application and the matching borrower.')
    const installments = (data.loan_installments || []).filter((item) => item.loan_reference === next.loan_reference).sort((a, b) => a.installment_no - b.installment_no)
    const principalOutstanding = installments.reduce((sum, item) => sum + Number(item.principal_due) - Number(item.principal_paid), 0)
    const interestOutstanding = installments.reduce((sum, item) => sum + Number(item.interest_due) - Number(item.interest_paid), 0)
    if (Number(next.principal_paid) > principalOutstanding || Number(next.interest_paid) > interestOutstanding) throw new Error('Repayment allocation exceeds remaining scheduled principal or interest.')
    let principalLeft = Number(next.principal_paid)
    let interestLeft = Number(next.interest_paid)
    for (const installment of installments) {
      const principalDue = Math.min(principalLeft, Number(installment.principal_due) - Number(installment.principal_paid))
      const interestDue = Math.min(interestLeft, Number(installment.interest_due) - Number(installment.interest_paid))
      installment.principal_paid = Number(installment.principal_paid) + principalDue
      installment.interest_paid = Number(installment.interest_paid) + interestDue
      if (principalDue || interestDue) installment.status = installment.principal_paid === Number(installment.principal_due) && installment.interest_paid === Number(installment.interest_due) ? 'Paid' : 'Partial'
      principalLeft -= principalDue
      interestLeft -= interestDue
      if (!principalLeft && !interestLeft) break
    }
    const unpaid = installments.filter((item) => Number(item.principal_due) > Number(item.principal_paid) || Number(item.interest_due) > Number(item.interest_paid))
    application.status = unpaid.length === 0 ? 'Cleared' : unpaid.some((item) => item.due_date < new Date().toISOString().slice(0, 10)) ? 'In arrears' : 'Current'
    data.cash_movements ||= []
    data.cash_movements.unshift({ id: crypto.randomUUID(), account_name: application.cash_account, direction: 'In', category: 'Loan repayment', description: `Repayment for ${next.loan_reference}`, amount: Number(next.amount), date: next.date, reference: next.reference })
  }

  if (index < 0) rows.unshift(next)
  else rows[index] = next
  data[table] = rows
  writeLocal(data)
}

export async function deleteRecord(table, id) {
  if (['cash_movements', 'loan_repayments', 'loan_installments', 'unit_cashflows'].includes(table)) throw new Error('This financial record is system-managed or append-only.')
  if (supabase) {
    const { error } = await supabase.from(table).delete().eq('id', id)
    if (error) throw error
    return
  }
  const data = readLocal()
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