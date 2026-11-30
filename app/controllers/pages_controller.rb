class PagesController < ApplicationController
  def simulator
    @choices = SimulatorChoices.new(params)
    @careers = Career.order(:name)
    @cities = City.order(:name)
    @education_levels = EducationLevel.order(:typical_borrow, :id)
    @results = SimulatorResults.new(
      gross: @choices.annual_salary,
      state_rate: @choices.city&.state_income_tax_rate,
      monthly_rent: @choices.monthly_rent,
      borrow: @choices.borrow,
      savings_percent: @choices.savings,
      loan_rate: @choices.loan_rate,
      loan_years: @choices.loan_years,
      fixed_costs: @choices.fixed_costs,
      safety_net_months: @choices.months
    )
  end

  def compare
  end
end
