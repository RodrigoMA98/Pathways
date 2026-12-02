class PagesController < ApplicationController
  def simulator
    @choices = SimulatorChoices.new(params)
    @career_options = Career.grouped_for_select
    @cities = City.order(:name)
    @education_levels = EducationLevel.order(:typical_borrow, :id)
    @results = @choices.results
  end

  def compare
    @choices = ComparisonChoices.new(params)
    @career_options = Career.grouped_for_select
    @cities = City.order(:name)
    @comparison = CityComparison.new(@choices.choices_a.results, @choices.choices_b.results)
  end

  # Data and sources. The BLS, HUD and Tax Foundation details come from the rows we loaded.
  def sources
    @career_source = Career.where.not(source_url: nil).order(:id).first
    @city_source = City.where.not(rent_source_url: nil).order(:id).first
    @loan_rate = Assumption.value_of("loan_rate")
  end
end
