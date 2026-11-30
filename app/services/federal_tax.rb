# Federal income tax for a single filer, tax year 2026, wages only.
# Source: IRS Rev. Proc. 2025-32.
#
# Takes a plain number (yearly gross pay). Amounts are exact (BigDecimal, not
# rounded), so round only when you show them. Unknown (nil) gross gives nil.
class FederalTax
  # Standard deduction: the part of pay that is not taxed at all.
  STANDARD_DEDUCTION = BigDecimal(16100)

  # [top of bracket, rate]. Each rate applies only to the slice of income
  # inside its bracket (marginal), not to all income. nil means no top.
  BRACKETS = [
    [BigDecimal(12400), BigDecimal("0.10")],
    [BigDecimal(50400), BigDecimal("0.12")],
    [BigDecimal(105700), BigDecimal("0.22")],
    [BigDecimal(201775), BigDecimal("0.24")],
    [BigDecimal(256225), BigDecimal("0.32")],
    [BigDecimal(640600), BigDecimal("0.35")],
    [nil, BigDecimal("0.37")]
  ].freeze

  def initialize(gross)
    parsed = BigDecimal(gross.to_s, exception: false)
    @gross = parsed && [parsed, 0].max
  end

  # Pay left to tax after the standard deduction (never below zero).
  def taxable_income
    return if @gross.nil?

    [@gross - STANDARD_DEDUCTION, 0].max
  end

  # Federal tax for the year.
  def tax
    return if @gross.nil?

    total = BigDecimal(0)
    previous_top = BigDecimal(0)

    BRACKETS.each do |top, rate|
      break if taxable_income <= previous_top

      slice_top = top ? [taxable_income, top].min : taxable_income
      total += (slice_top - previous_top) * rate
      previous_top = top
    end

    total
  end

  # Rate on the next dollar earned: the bracket the last taxed dollar is in.
  # 0 when nothing is taxed. Exactly on a bracket edge stays in the lower one.
  def marginal_rate
    return if @gross.nil?
    return BigDecimal(0) if taxable_income.zero?

    BRACKETS.find { |top, _rate| top.nil? || taxable_income <= top }.last
  end

  # Share of all pay that goes to federal income tax (tax / gross).
  def average_rate
    return if @gross.nil?
    return BigDecimal(0) if @gross.zero?

    tax / @gross
  end
end
