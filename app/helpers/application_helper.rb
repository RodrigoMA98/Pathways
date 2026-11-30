module ApplicationHelper
  DUMMY_SOURCE = "DUMMY"

  # True when any row in the app is sample data. Drives the "Sample data" banner.
  def sample_data?
    [Career, City, WageEstimate, EducationLevel, Assumption].any? do |model|
      model.exists?(source: DUMMY_SOURCE)
    end
  end
end
