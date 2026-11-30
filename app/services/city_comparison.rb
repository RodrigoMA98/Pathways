# Compares one career in two cities (A and B) row by row, and picks the row
# with the biggest gap. It adds no new finance math: every number comes from
# the two SimulatorResults (which use the tax, rent, budget and emergency
# fund services). It only lines them up and takes differences.
#
# Takes two SimulatorResults (plain Ruby objects, not database records).
# Amounts are exact (BigDecimal, not rounded); round only when showing them.
class CityComparison
  # A gap must be bigger than 0.5% to count as a gap.
  MIN_CHANGE = BigDecimal("0.005")

  # a, b: the value in city A and city B (nil if unknown).
  # a_label, b_label: words that go with a value (rent affordability, or
  #   "No savings" when savings is 0).
  # unit: :dollars, :points (a share, shown as percentage points) or :months.
  # difference: B minus A. change: difference / |A|, the percent change.
  # status: :ok, :unknown (something is not known yet) or :not_comparable
  #   (for example, one city has no savings, so there is no time to build).
  Row = Data.define(:key, :label, :note, :unit, :a, :b, :a_label, :b_label, :difference, :change, :status)

  def initialize(results_a, results_b)
    @a = results_a
    @b = results_b
  end

  # The seven rows, in order.
  def rows
    @rows ||= [
      row(:salary, "Salary", "a year", :dollars, @a.annual_salary, @b.annual_salary),
      row(:total_taxes, "Total taxes", "a year: federal, payroll, state", :dollars, @a.total_taxes, @b.total_taxes),
      row(:take_home, "Take-home pay", "a month", :dollars, @a.monthly_take_home, @b.monthly_take_home),
      row(:rent, "Rent", "a year", :dollars, @a.annual_rent, @b.annual_rent),
      row(:left_after_rent, "Left after rent", "a year", :dollars, @a.left_after_rent, @b.left_after_rent),
      row(:rent_share, "Rent share of salary", nil, :points, @a.rent_share, @b.rent_share,
        a_label: @a.rent_label, b_label: @b.rent_label),
      row(:time_to_build, "Time to build safety net", months_note, :months,
        @a.safety_net.months_to_build, @b.safety_net.months_to_build,
        a_label: no_savings_label(@a), b_label: no_savings_label(@b))
    ]
  end

  # The row with the largest percent change between the two cities, or nil.
  # Rows where A is zero or either value is unknown are skipped, and the
  # change must be more than 0.5%.
  def biggest_gap
    best = rows.reject { |row| row.change.nil? }.max_by { |row| row.change.abs }
    best if best && best.change.abs > MIN_CHANGE
  end

  # True when rows can be compared but the two cities look the same.
  def similar?
    rows.any? { |row| !row.change.nil? } && biggest_gap.nil?
  end

  # True when the two cities have different state income tax rates.
  def state_rates_differ?
    rate_a = BigDecimal(@a.state_rate.to_s, exception: false)
    rate_b = BigDecimal(@b.state_rate.to_s, exception: false)
    !rate_a.nil? && !rate_b.nil? && rate_a != rate_b
  end

  private

  def row(key, label, note, unit, value_a, value_b, a_label: nil, b_label: nil)
    value_a = decimal(value_a)
    value_b = decimal(value_b)
    both_known = !value_a.nil? && !value_b.nil?
    difference = value_b - value_a if both_known
    change = difference / value_a.abs if both_known && !value_a.zero?

    Row.new(key: key, label: label, note: note, unit: unit, a: value_a, b: value_b,
      a_label: a_label, b_label: b_label, difference: difference, change: change,
      status: status_for(value_a, a_label, value_b, b_label))
  end

  # Use exact decimals, so whole numbers never divide as integers.
  def decimal(value)
    BigDecimal(value.to_s, exception: false)
  end

  def status_for(value_a, label_a, value_b, label_b)
    return :unknown if (value_a.nil? && label_a.nil?) || (value_b.nil? && label_b.nil?)
    return :not_comparable if value_a.nil? || value_b.nil?

    :ok
  end

  def no_savings_label(results)
    "No savings" if results.safety_net.not_saving?
  end

  def months_note
    months = @a.safety_net.months
    return if months.nil?

    "#{months.to_i} #{(months.to_i == 1) ? "month" : "months"} of expenses"
  end
end
