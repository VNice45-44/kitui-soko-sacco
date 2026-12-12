import { createClient } from '@supabase/supabase-js'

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
}

const storageKey = 'kitui-soko-sacco-demo-v1'

function readLocal() {
  const saved = localStorage.getItem(storageKey)
  if (saved) return JSON.parse(saved)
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
    const query = record.id
      ? supabase.from(table).update(record).eq('id', record.id)
      : supabase.from(table).insert(record)
    const { error } = await query
    if (error) throw error
    return
  }
  const data = readLocal()
  const rows = data[table] || []
  const next = { ...record, id: record.id || crypto.randomUUID() }
  const index = rows.findIndex((row) => row.id === next.id)
  if (index < 0) rows.unshift(next)
  else rows[index] = next
  data[table] = rows
  writeLocal(data)
}

export async function deleteRecord(table, id) {
  if (supabase) {
    const { error } = await supabase.from(table).delete().eq('id', id)
    if (error) throw error
    return
  }
  const data = readLocal()
  data[table] = (data[table] || []).filter((row) => row.id !== id)
  writeLocal(data)
}

export function subscribeToAuth(callback) {
  return supabase?.auth.onAuthStateChange((_event, session) => callback(session))
}