# Take-home pay: gross pay minus federal income tax, payroll tax and state
# income tax. It is the money that actually reaches your bank account
# (before rent, food, savings and so on).
#
# Takes plain numbers (yearly gross pay, state rate like 0.0495). Amounts are
# exact (BigDecimal, not rounded), so take-home is figured from unrounded
# taxes. If anything needed is unknown (nil), the answer is nil.
class TakeHome
  def initialize(gross, state_rate)
    parsed = BigDecimal(gross.to_s, exception: false)
    @gross = parsed && [parsed, 0].max
    @state_rate = state_rate
  end

  def federal
    FederalTax.new(@gross).tax
  end

  def payroll
    PayrollTax.new(@gross).total
  end

  def state
    StateTax.new(@gross, @state_rate).tax
  end

  # All three taxes added up.
  def total_tax
    taxes = [federal, payroll, state]
    return if taxes.any?(&:nil?)

    taxes.sum
  end

  # Take-home for the year.
  def annual
    return if total_tax.nil?

    @gross - total_tax
  end

  # Take-home per month (a twelfth of the year).
  def monthly
    return if annual.nil?

    annual / 12
  end
end
