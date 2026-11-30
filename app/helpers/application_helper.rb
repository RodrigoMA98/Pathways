module ApplicationHelper
  DUMMY_SOURCE = "DUMMY"

  # True when any row in the app is sample data. Drives the "Sample data" banner.
  def sample_data?
    [Career, City, WageEstimate, EducationLevel, Assumption].any? do |model|
      model.exists?(source: DUMMY_SOURCE)
    end
  end

  # "$97,550" for a number, or "Data coming soon" when we do not have it (nil).
  def money_or_soon(amount)
    return "Data coming soon" if amount.nil?

    number_to_currency(amount, precision: 0)
  end
end
