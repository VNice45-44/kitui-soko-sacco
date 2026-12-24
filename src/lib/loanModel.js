const periodsPerYear = { monthly: 12, fortnightly: 26, weekly: 52 }
const cents = (value) => Math.round((Number(value) + Number.EPSILON) * 100) / 100

function addMonths(date, months) {
  const source = new Date(`${date}T00:00:00.000Z`)
  const day = source.getUTCDate()
  source.setUTCDate(1)
  source.setUTCMonth(source.getUTCMonth() + months)
  const lastDay = new Date(Date.UTC(source.getUTCFullYear(), source.getUTCMonth() + 1, 0)).getUTCDate()
  source.setUTCDate(Math.min(day, lastDay))
  return source.toISOString().slice(0, 10)
}

function addDays(date, days) {
  const result = new Date(`${date}T00:00:00.000Z`)
  result.setUTCDate(result.getUTCDate() + days)
  return result.toISOString().slice(0, 10)
}

export function buildLoanSchedule(application, product) {
  const frequency = product.repayment_frequency
  const periods = periodsPerYear[frequency]
  const termMonths = Number(application.term_months)
  const count = frequency === 'monthly' ? termMonths : Math.ceil(termMonths * periods / 12)
  const principal = cents(application.principal)
  const rate = Number(product.interest_rate) / 100 / periods
  const flatInterest = product.interest_method === 'flat'
    ? cents(principal * Number(product.interest_rate) / 100 * termMonths / 12)
    : 0
  const installment = product.interest_method === 'reducing_balance' && rate > 0
    ? cents(principal * rate / (1 - (1 + rate) ** -count))
    : cents((principal + flatInterest) / count)
  let balance = principal

  return Array.from({ length: count }, (_, index) => {
    const interest = product.interest_method === 'flat' ? cents(flatInterest / count)
      : product.interest_method === 'reducing_balance' ? cents(balance * rate) : 0
    const principalDue = index === count - 1 ? balance : cents(Math.min(balance, installment - interest))
    balance = cents(balance - principalDue)
    const dueDate = frequency === 'monthly'
      ? addMonths(application.first_due_date, index)
      : addDays(application.first_due_date, index * (frequency === 'fortnightly' ? 14 : 7))

    return {
      loan_reference: application.loan_reference,
      installment_no: index + 1,
      due_date: dueDate,
      principal_due: principalDue,
      interest_due: interest,
      principal_paid: 0,
      interest_paid: 0,
      status: 'Due',
    }
  })
}
