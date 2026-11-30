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

  BAR_LABEL_MIN_SHARE = BigDecimal("0.07") # a segment must be at least 7% wide to hold a label

  # Inline width for a bar segment, like "width: 12.95%".
  def bar_segment_style(part)
    "width: #{number_with_precision(part.bar_share * 100, precision: 2)}%"
  end

  # CSS class with the fill or pattern for a part, like "seg-federal-tax".
  def bar_segment_class(part)
    "seg-#{part.key.to_s.dasherize}"
  end

  # Show a percent inside a segment only when it is wide enough, and only when
  # the bar is drawn to scale (not when rent is more than take-home pay).
  def bar_label?(breakdown, part)
    !breakdown.rent_exceeds_take_home? && part.bar_share >= BAR_LABEL_MIN_SHARE
  end

  # Spoken description of the bar for screen readers.
  def breakdown_aria_label(parts)
    "Bar showing one year of salary split into: " +
      parts.map { |part| "#{part.name} #{money_or_soon(part.amount)}" }.join(", ")
  end

  # "Out of every $100 you earn, about $13 goes to federal tax, ..."
  def breakdown_summary(dollars)
    "Out of every $100 you earn, about $#{dollars[:federal_tax]} goes to federal tax, " \
      "$#{dollars[:payroll_tax]} to payroll tax, $#{dollars[:state_tax]} to state tax, " \
      "and $#{dollars[:rent]} to rent. That leaves about $#{dollars[:left_after_rent]}."
  end

  BUDGET_OUTFLOWS = %i[rent loan_payment food utilities transport fun savings].freeze

  # Money going out shows with a minus sign, like "-$1,581". Money in and
  # money left show as they are.
  def budget_amount(line)
    return money_or_soon(line.amount) unless BUDGET_OUTFLOWS.include?(line.key) && line.amount.positive?

    "-#{money_or_soon(line.amount)}"
  end

  # "Paid back over 10 years at 6.52% (sample)." from the assumptions table.
  def loan_terms_text(rate, years)
    return "Loan terms: Data coming soon" if rate.nil? || years.nil?

    "Paid back over #{pluralize(number_with_precision(years, precision: 1, strip_insignificant_zeros: true), "year")} " \
      "at #{percent_or_soon(rate, 2)} (sample)."
  end

  MAX_SAFETY_NET_DOTS = 36

  # "About <em>10 months</em>", or "<em>Less than 1 month</em>" when it takes
  # under a month. Months are rounded to the nearest whole month.
  def build_time_phrase(months_to_build)
    if months_to_build < 1
      content_tag(:em, "Less than 1 month")
    else
      safe_join(["About ", content_tag(:em, pluralize(months_to_build.round, "month"))])
    end
  end

  # "3 months" or "1 month" (the months of expenses wanted).
  def months_wanted_text(months)
    pluralize(months.to_i, "month")
  end

  # One dot per month to build (at least 1, at most 36).
  def safety_net_dot_count(months_to_build)
    months_to_build.round.clamp(1, MAX_SAFETY_NET_DOTS)
  end

  # Text that carries the same information as the dots.
  def safety_net_dots_label(months_to_build)
    return "One dot stands for less than 1 month of saving." if months_to_build < 1

    rounded = months_to_build.round
    label = "Each dot is one month of saving: about #{pluralize(rounded, "month")} in all."
    label += " The first #{MAX_SAFETY_NET_DOTS} dots are shown." if rounded > MAX_SAFETY_NET_DOTS
    label
  end
end
