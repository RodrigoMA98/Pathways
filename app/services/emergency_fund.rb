# Emergency fund (safety net): money set aside for surprises, like losing a
# job or a big repair. A common goal is 3 to 6 months of expenses.
#   Target          = months wanted x monthly expenses.
#   Months to build = target / monthly savings.
#
# Takes plain numbers (monthly expenses, monthly savings, months wanted).
# Amounts are exact (BigDecimal, not rounded). Months to build is nil when
# savings is 0 or negative (it would never be built), and never infinity or
# NaN. If an input is unknown (nil), the target and months to build are nil.
class EmergencyFund
  attr_reader :months

  def initialize(monthly_expenses:, monthly_savings:, months:)
    expenses = parse(monthly_expenses)
    @monthly_expenses = expenses && [expenses, 0].max
    @monthly_savings = parse(monthly_savings)
    wanted = parse(months)
    @months = wanted && [wanted, 0].max
  end

  # How much money the safety net should hold.
  def target
    return if @monthly_expenses.nil? || @months.nil?

    @months * @monthly_expenses
  end

  # How many months of saving it takes to reach the target. nil if not saving.
  def months_to_build
    return if target.nil? || @monthly_savings.nil? || not_saving?

    target / @monthly_savings
  end

  # True when savings is 0 or negative, so the safety net never gets built.
  def not_saving?
    !@monthly_savings.nil? && @monthly_savings <= 0
  end

  private

  def parse(value)
    BigDecimal(value.to_s, exception: false)
  end
end
