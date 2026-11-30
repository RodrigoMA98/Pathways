class PagesController < ApplicationController
  def simulator
    @choices = SimulatorChoices.new(params)
    @careers = Career.order(:name)
    @cities = City.order(:name)
    @education_levels = EducationLevel.order(:typical_borrow, :id)
    @results = @choices.results
  end

  def compare
    @choices = ComparisonChoices.new(params)
    @careers = Career.order(:name)
    @cities = City.order(:name)
    @comparison = CityComparison.new(@choices.choices_a.results, @choices.choices_b.results)
  end
end
