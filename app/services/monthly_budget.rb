# One month of money: where take-home pay goes, and what is left.
#   Monthly savings = savings rate x yearly salary before taxes / 12.
#   (The course guideline is about 15% of pre-tax income.)
#   Total expenses  = rent + loan payment + food + transport + fun.
#   (Rent already includes basic utilities: HUD Fair Market Rent counts them.)
#   Money left      = take-home pay - total expenses - savings (can be negative).
#
# Takes plain monthly numbers, the yearly gross salary (before taxes), and a
# savings rate like 0.15 for 15%.
# Amounts are exact (BigDecimal, not rounded). If any input is unknown (nil),
# there are no lines or totals (nil). Shares are nil when take-home pay is 0.
class MonthlyBudget
  # amount: dollars for the month (positive; money left can be negative).
  # share: amount / take-home pay.
  Line = Data.define(:key, :name, :amount, :share)

  def initialize(gross:, take_home:, rent:, loan_payment:, savings_rate:, food:, transport:, fun:)
    @gross = parse(gross)
    @take_home = parse(take_home)
    @rent = parse(rent)
    @loan_payment = parse(loan_payment)
    @savings_rate = parse(savings_rate)
    @food = parse(food)
    @transport = parse(transport)
    @fun = parse(fun)
  end

  def monthly_savings
    return unless available?

    @gross * @savings_rate / 12
  end

  def total_expenses
    return unless available?

    @rent + @loan_payment + @food + @transport + @fun
  end

  def money_left
    return unless available?

    @take_home - total_expenses - monthly_savings
  end

  # True when spending and savings are more than take-home pay.
  def over_budget?
    available? && money_left.negative?
  end

  # The table rows, in order.
  def lines
    return unless available?

    [
      line(:take_home, "Take-home pay", @take_home),
      line(:rent, "Rent (includes basic utilities)", @rent),
      line(:loan_payment, "Student loan payment", @loan_payment),
      line(:food, "Food", @food),
      line(:transport, "Transportation", @transport),
      line(:fun, "Fun", @fun),
      line(:savings, "Savings", monthly_savings),
      line(:money_left, "Money left", money_left)
    ]
  end

  private

  def parse(value)
    parsed = BigDecimal(value.to_s, exception: false)
    parsed && [parsed, 0].max
  end

  def available?
    [@gross, @take_home, @rent, @loan_payment, @savings_rate, @food, @transport, @fun].none?(&:nil?)
  end

  def line(key, name, amount)
    share = amount / @take_home unless @take_home.zero?
    Line.new(key: key, name: name, amount: amount, share: share)
  end
end
