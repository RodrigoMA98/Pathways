# The choices for the Compare cities page: one career, two cities (A and B),
# and the education, borrow, savings and months choices from the simulator.
# Nothing is saved: the values come from the URL params. It builds one
# SimulatorChoices for each city, so both cities use the same assumptions.
class ComparisonChoices
  DEFAULT_CITY_B = "Austin, TX"
  FALLBACK_CITY_B = "Chicago, IL" # used when City A is already Austin

  attr_reader :choices_a, :choices_b

  def initialize(params = {})
    shared = {
      career_id: params[:career_id], education_level_id: params[:education_level_id],
      borrow: params[:borrow], savings: params[:savings], months: params[:months]
    }

    @choices_a = SimulatorChoices.new(shared.merge(city_id: params[:city_a_id]))
    default_b = (choices_a.city&.name == DEFAULT_CITY_B) ? FALLBACK_CITY_B : DEFAULT_CITY_B
    @choices_b = SimulatorChoices.new(shared.merge(city_id: params[:city_b_id]), default_city: default_b)
  end

  def career = choices_a.career

  def city_a = choices_a.city

  def city_b = choices_b.city

  def education_level = choices_a.education_level

  def borrow = choices_a.borrow

  def savings = choices_a.savings

  def months = choices_a.months
end
