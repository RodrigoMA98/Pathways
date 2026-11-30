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

  # "19.4%" for a rate like 0.194, or "Data coming soon" when unknown (nil).
  def percent_or_soon(rate, digits = 0)
    return "Data coming soon" if rate.nil?

    number_to_percentage(rate * 100, precision: digits)
  end

  RENT_ICONS = {"check" => "\u2713", "warning" => "!", "cross" => "\u2715"}.freeze

  # The symbol for an icon name from RentAffordability.
  def rent_icon_symbol(icon_name)
    RENT_ICONS.fetch(icon_name)
  end

  # Badge colors for a rent label. The text label and icon always show too,
  # so color is never the only signal.
  def rent_badge_classes(label)
    case label
    when "Affordable" then "bg-gold-soft"
    when "Cost-burdened" then "bg-cream-deep"
    else "bg-burgundy text-cream border-burgundy-dark"
    end
  end

  def rent_icon_classes(label)
    (label == "Severely burdened") ? "bg-cream text-burgundy" : "bg-charcoal text-cream"
  end
end
