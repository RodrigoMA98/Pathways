# Student loan payment: the same amount every month until the loan is paid off.
# Formula: M = L x r x (1+r)^n / ((1+r)^n - 1)
#   L = amount borrowed, r = monthly rate (yearly rate / 12), n = number of months.
# With a 0% rate, M = L / n.
#
# Takes plain numbers (amount borrowed, yearly rate like 0.0652 for 6.52%,
# years to pay back). Amounts are exact (BigDecimal, not rounded).
# Borrowing nothing (0 or nil) costs 0. If money is borrowed but the rate or
# years are unknown (nil), or years is 0 or less, the answer is nil.
class StudentLoan
  attr_reader :amount

  def initialize(amount, annual_rate, years)
    parsed_amount = BigDecimal(amount.to_s, exception: false)
    @amount = parsed_amount ? [parsed_amount, 0].max : BigDecimal(0)

    parsed_rate = BigDecimal(annual_rate.to_s, exception: false)
    @annual_rate = parsed_rate && [parsed_rate, 0].max

    parsed_years = BigDecimal(years.to_s, exception: false)
    months = parsed_years && (parsed_years * 12).round
    @months = months if months&.positive?
  end

  # What you pay each month.
  def monthly_payment
    return BigDecimal(0) if @amount.zero?
    return if @annual_rate.nil? || @months.nil?
    return @amount / @months if @annual_rate.zero?

    monthly_rate = @annual_rate / 12
    growth = (1 + monthly_rate)**@months
    @amount * monthly_rate * growth / (growth - 1)
  end

  # Everything you pay back over the life of the loan (borrowed amount plus interest).
  def total_repaid
    return BigDecimal(0) if @amount.zero?
    return if monthly_payment.nil?

    monthly_payment * @months
  end

  # The part of what you pay back that is interest (total repaid minus the amount borrowed).
  def total_interest
    return BigDecimal(0) if @amount.zero?
    return if total_repaid.nil?

    total_repaid - @amount
  end
end
