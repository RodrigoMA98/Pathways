# The student's choices for one page view. Nothing is saved: the values come
# from the URL params, and anything missing or out of range gets a safe default.
# This class only picks and tidies values. It does no finance math.
class SimulatorChoices
  DEFAULT_CAREER = "registered-nurse" # slug
  DEFAULT_CITY = "chicago" # slug
  DEFAULT_EDUCATION = "Bachelor's degree"

  BORROW = {min: 0, max: 100_000, step: 5_000}.freeze
  SAVINGS = {min: 0, max: 30, step: 5, default: 15}.freeze # percent of take-home pay
  MONTHS = {min: 1, max: 6, step: 1, default: 3}.freeze # months of expenses to save

  attr_reader :career, :city, :education_level, :borrow, :savings, :months

  def initialize(params = {}, default_city: DEFAULT_CITY)
    @career = Career.find_by(id: params[:career_id]) || Career.find_by(slug: DEFAULT_CAREER) || Career.first
    @city = City.find_by(id: params[:city_id]) || City.find_by(slug: default_city) || City.first
    @education_level = EducationLevel.find_by(id: params[:education_level_id]) ||
      EducationLevel.find_by(name: DEFAULT_EDUCATION) || EducationLevel.first

    @borrow = snap(params[:borrow], BORROW, education_level&.typical_borrow || 0)
    @savings = snap(params[:savings], SAVINGS, SAVINGS[:default])
    @months = snap(params[:months], MONTHS, MONTHS[:default])
  end

  # The salary rule (local median, else national median) lives in Career#salary_for.
  def salary
    return if career.nil? || city.nil?

    @salary ||= career.salary_for(city)
  end

  # Yearly pay for this career in this city. nil if we do not have it yet.
  def annual_salary
    salary&.amount
  end

  # True when the pay is the city's own median, false when it fell back to the national median.
  def local_salary?
    salary&.local
  end

  # True only when we have a national median to show because the local one is missing.
  def national_salary?
    !salary.nil? && !salary.amount.nil? && !salary.local
  end

  # The city's wage row for this career (local detail: low and high pay, sample size). nil if none.
  def wage_estimate
    return if career.nil? || city.nil?

    @wage_estimate ||= WageEstimate.find_by(career: career, city: city)
  end

  # The words under the salary: where the pay comes from. nil when there is no pay to label.
  def pay_label
    if local_salary?
      city.metro_area ? "Local pay, #{city.metro_area}" : "Local pay"
    elsif national_salary?
      "National data"
    end
  end

  # [lower-end pay, upper-end pay] (the 10th and 90th percent marks). National figures when pay fell back.
  def pay_range
    return [nil, nil] if salary.nil?

    local_salary? ? [wage_estimate&.wage_p10, wage_estimate&.wage_p90] : [career.p10, career.p90]
  end

  # True when the local estimate comes from a small sample.
  def small_sample?
    local_salary? && wage_estimate&.data_reliability == "lower"
  end

  # One bedroom rent per month. nil if we do not have it yet.
  def monthly_rent
    city&.rent_1br_monthly
  end

  # Loan terms and monthly fixed costs come from the assumptions table.
  # nil if an assumption is missing.
  def loan_rate
    Assumption.value_of("loan_rate")
  end

  def loan_years
    Assumption.value_of("loan_years")
  end

  def fixed_costs
    %w[food utilities transport fun].to_h { |key| [key.to_sym, Assumption.value_of(key)] }
  end

  # All the numbers for this career and city, ready to show.
  def results
    @results ||= SimulatorResults.new(
      gross: annual_salary,
      state_rate: city&.state_income_tax_rate,
      monthly_rent: monthly_rent,
      borrow: borrow,
      savings_percent: savings,
      loan_rate: loan_rate,
      loan_years: loan_years,
      fixed_costs: fixed_costs,
      safety_net_months: months
    )
  end

  private

  # Turn a param into a whole number inside the slider range, on a slider step.
  def snap(value, range, fallback)
    number = Integer(value, exception: false) || fallback
    number = number.clamp(range[:min], range[:max])
    range[:min] + ((number - range[:min]).to_f / range[:step]).round * range[:step]
  end
end
