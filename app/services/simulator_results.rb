# All the numbers the results cards show, in one place, so views do no math.
# It puts the tax and rent services together and adds two simple pieces:
# monthly pay (a twelfth of the year) and what is left after rent.
#
# Takes plain numbers: yearly gross pay, state tax rate (0.0495 is 4.95%),
# one bedroom rent per month, amount borrowed, savings in percent of salary before taxes (15 is 15%),
# loan rate and years, the three monthly fixed costs (food,
# transport, fun), and months of safety net wanted. Amounts are exact (BigDecimal, not rounded);
# round only when showing them. Anything that cannot be figured is nil.
class SimulatorResults
  attr_reader :state_rate, :loan_rate, :loan_years

  def initialize(gross:, state_rate:, monthly_rent:, borrow:, savings_percent:, loan_rate:, loan_years:, fixed_costs:, safety_net_months:)
    parsed = BigDecimal(gross.to_s, exception: false)
    @gross = parsed && [parsed, 0].max
    @state_rate = state_rate
    @monthly_rent = monthly_rent
    @loan = StudentLoan.new(borrow, loan_rate, loan_years)
    @loan_rate = loan_rate
    @loan_years = loan_years
    @fixed_costs = fixed_costs
    @safety_net_months = safety_net_months
    percent = BigDecimal(savings_percent.to_s, exception: false)
    @savings_rate = percent && percent / 100 # 15 (percent) becomes 0.15
    @take_home = TakeHome.new(@gross, state_rate)
    @federal = FederalTax.new(@gross)
    @rent = RentAffordability.new(@gross, monthly_rent)
  end

  # Salary for the year, before any taxes.
  def annual_salary
    @gross
  end

  # What the salary looks like "on paper" each month (a twelfth of the year).
  def monthly_salary
    return if @gross.nil?

    @gross / 12
  end

  # Federal, payroll and state tax added up, for the year.
  def total_taxes
    @take_home.total_tax
  end

  # Pay that reaches your bank account after the three taxes.
  def annual_take_home
    @take_home.annual
  end

  def monthly_take_home
    @take_home.monthly
  end

  # Federal tax divided by salary.
  def average_federal_rate
    @federal.average_rate
  end

  # Federal rate on your last dollars earned (the top bracket you reach).
  def top_bracket_rate
    @federal.marginal_rate
  end

  def monthly_rent
    @rent.monthly_rent
  end

  def annual_rent
    @rent.annual_rent
  end

  def rent_share
    @rent.rent_share
  end

  def rent_label
    @rent.label
  end

  def rent_icon
    @rent.icon
  end

  # Take-home pay minus a year of rent. This is before food and other costs.
  def left_after_rent
    return if annual_take_home.nil? || annual_rent.nil?

    annual_take_home - annual_rent
  end

  def monthly_left_after_rent
    return if left_after_rent.nil?

    left_after_rent / 12
  end

  # Where each dollar of salary goes (the stacked bar).
  def breakdown
    @breakdown ||= SalaryBreakdown.new(
      gross: @gross, state_rate: @state_rate, monthly_rent: @monthly_rent, loan_payment: monthly_loan_payment
    )
  end

  # What you pay on the student loan each month.
  def monthly_loan_payment
    @loan.monthly_payment
  end

  # The student loan, as StudentLoan figures it: amount, rate, years, total repaid and interest.
  def loan_amount
    @loan.amount
  end

  def loan_total_repaid
    @loan.total_repaid
  end

  def loan_total_interest
    @loan.total_interest
  end

  # One month of money: lines, savings, and money left.
  def budget
    @budget ||= MonthlyBudget.new(
      gross: @gross,
      take_home: monthly_take_home,
      rent: @monthly_rent,
      loan_payment: monthly_loan_payment,
      savings_rate: @savings_rate,
      food: @fixed_costs[:food],
      transport: @fixed_costs[:transport],
      fun: @fixed_costs[:fun]
    )
  end

  # The safety net, using the budget's expenses and savings as they are.
  def safety_net
    @safety_net ||= EmergencyFund.new(
      monthly_expenses: budget.total_expenses,
      monthly_savings: budget.monthly_savings,
      months: @safety_net_months
    )
  end
end
