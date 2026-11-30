class PagesController < ApplicationController
  def simulator
    @choices = SimulatorChoices.new(params)
    @careers = Career.order(:name)
    @cities = City.order(:name)
    @education_levels = EducationLevel.order(:typical_borrow, :id)
  end

  def compare
  end
end
