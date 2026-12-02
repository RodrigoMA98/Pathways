# Where each dollar of salary goes: federal tax, payroll tax, state tax, rent,
# the student loan, and what is left after rent and the loan. The parts add up
# to the whole salary.
#
# Takes plain numbers: yearly gross pay, state tax rate (0.0495 is 4.95%),
# one bedroom rent per month, and the student loan payment per month (from
# StudentLoan, not figured again here). Amounts and shares are exact
# (BigDecimal, not rounded). If anything is unknown (nil), or gross pay is 0
# (a share of nothing cannot be figured), there are no parts (nil).
class SalaryBreakdown
  # key: used for styling. amount: dollars for the year (can be negative for
  # "left after rent and loan"). share: amount / salary. bar_share: the width of
  # this part in the bar, never below 0 and rescaled to total exactly 100%.
  Part = Data.define(:key, :name, :amount, :share, :bar_share)

  def initialize(gross:, state_rate:, monthly_rent:, loan_payment:)
    parsed = BigDecimal(gross.to_s, exception: false)
    @gross = parsed && [parsed, 0].max
    @federal = FederalTax.new(@gross).tax
    @payroll = PayrollTax.new(@gross).total
    @state = StateTax.new(@gross, state_rate).tax
    @rent = RentAffordability.new(@gross, monthly_rent).annual_rent
    monthly_loan = BigDecimal(loan_payment.to_s, exception: false)
    @loan = monthly_loan && monthly_loan * 12 # a year of loan payments
  end

  # The parts: every part but the last from smallest to largest by yearly
  # dollars, then "Left after rent and loan" last. nil when we cannot figure them yet.
  def parts
    return unless available?

    @parts ||= build_parts
  end

  # True when rent plus the loan is more than take-home pay (so nothing is left).
  def rent_and_loan_exceed_take_home?
    return false if parts.nil?

    parts.last.amount.negative?
  end

  # True when there is a student loan payment to show.
  def loan?
    available? && @loan.positive?
  end

  # "Out of every $100 you earn, about $N goes to...", in whole dollars.
  # Every part but the last is rounded, and "left after rent and loan" is
  # whatever remains of $100, so the numbers in the sentence always add up.
  def dollars_per_100
    return if parts.nil?

    spent = parts.first(parts.size - 1).to_h { |part| [part.key, (part.share * 100).round] }
    spent.merge(left_after_rent: 100 - spent.values.sum)
  end

  private

  def available?
    !@gross.nil? && @gross.positive? && [@federal, @payroll, @state, @rent, @loan].none?(&:nil?)
  end

  def build_parts
    left = @gross - @federal - @payroll - @state - @rent - @loan
    spending = [
      [:federal_tax, "Federal tax", @federal],
      [:payroll_tax, "Payroll tax", @payroll],
      [:state_tax, "State tax", @state],
      [:rent, "Rent", @rent],
      [:student_loan, "Student loan", @loan]
    ]
    # Smallest first. Ties keep the order above.
    amounts = spending.each_with_index.sort_by { |(_key, _name, amount), index| [amount, index] }.map(&:first)
    amounts << [:left_after_rent, "Left after rent and loan", left]

    shares = amounts.map { |_key, _name, amount| amount / @gross }
    bar_shares = rescale(shares.map { |share| [share, 0].max })

    amounts.each_with_index.map do |(key, name, amount), index|
      Part.new(key: key, name: name, amount: amount, share: shares[index], bar_share: bar_shares[index])
    end
  end

  # Make the bar widths add up to exactly 100% (matters when spending is too high).
  def rescale(shares)
    total = shares.sum
    return shares if total.zero?

    shares.map { |share| share / total }
  end
end
