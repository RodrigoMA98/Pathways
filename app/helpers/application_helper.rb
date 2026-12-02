module ApplicationHelper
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

  # "$77,410 to $119,260", or "Data coming soon" when either end is unknown.
  def pay_range_text(low, high)
    return "Data coming soon" if low.nil? || high.nil?

    "#{money_or_soon(low)} to #{money_or_soon(high)}"
  end

  # Small tag next to a salary that is the national median, not the city's own.
  def national_tag
    safe_join([" ", content_tag(:span, "National data", class: "ml-1.5 whitespace-nowrap rounded-full border-2 border-current px-2 py-px text-[0.8rem] font-extrabold")])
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

  BAR_LABEL_MIN_SHARE = BigDecimal("0.045") # a segment shows a label when it reads as 5% or more
  BAR_LABEL_COMPACT_BELOW = BigDecimal("0.07") # narrower segments get a smaller label

  # Inline width for a bar segment, like "width: 12.95%".
  def bar_segment_style(part)
    "width: #{number_with_precision(part.bar_share * 100, precision: 2)}%"
  end

  # CSS class with the fill or pattern for a part, like "seg-federal-tax".
  def bar_segment_class(part)
    "seg-#{part.key.to_s.dasherize}"
  end

  # Show a percent inside a segment only when it is wide enough, and only when
  # the bar is drawn to scale (not when spending is more than take-home pay).
  def bar_label?(breakdown, part)
    !breakdown.rent_and_loan_exceed_take_home? && part.bar_share >= BAR_LABEL_MIN_SHARE
  end

  # Narrow segments get a smaller label with less padding, so "5%" still fits.
  def bar_label_class(part)
    (part.bar_share < BAR_LABEL_COMPACT_BELOW) ? "seg-label seg-label-compact" : "seg-label"
  end

  # Spoken description of the bar for screen readers.
  def breakdown_aria_label(parts)
    "Bar showing one year of salary split into: " +
      parts.map { |part| "#{part.name} #{money_or_soon(part.amount)}" }.join(", ")
  end

  # "Out of every $100 you earn, about $13 goes to federal tax, ... That leaves about $50."
  # The student loan part is left out when it rounds to $0.
  def breakdown_summary(dollars)
    spending = ["$#{dollars[:federal_tax]} goes to federal tax", "$#{dollars[:payroll_tax]} to payroll tax",
      "$#{dollars[:state_tax]} to state tax"]
    if dollars[:student_loan].positive?
      spending += ["$#{dollars[:rent]} to rent", "$#{dollars[:student_loan]} to your student loan"]
    else
      spending << "$#{dollars[:rent]} to rent"
    end
    "Out of every $100 you earn, about #{spending[0..-2].join(", ")} and #{spending.last}. " \
      "That leaves about $#{dollars[:left_after_rent]}."
  end

  # The warning when spending is more than take-home pay.
  def breakdown_warning(has_loan)
    has_loan ? "Your rent and student loan are more than your take-home pay." : "Your rent is more than your take-home pay."
  end

  # "Borrowing $40,000 at 6.52% over 10 years: $455 a month, $54,552 total repaid, $14,552 of that is interest."
  def student_loan_summary(results)
    return "You are not borrowing for school." if results.loan_amount&.zero?

    values = [results.loan_rate, results.loan_years, results.monthly_loan_payment, results.loan_total_repaid, results.loan_total_interest]
    return "Data coming soon" if results.loan_amount.nil? || values.any?(&:nil?)

    years = pluralize(number_with_precision(results.loan_years, precision: 1, strip_insignificant_zeros: true), "year")
    "Borrowing #{money_or_soon(results.loan_amount)} at #{percent_or_soon(results.loan_rate, 2)} over #{years}: " \
      "#{money_or_soon(results.monthly_loan_payment)} a month, #{money_or_soon(results.loan_total_repaid)} total repaid, " \
      "#{money_or_soon(results.loan_total_interest)} of that is interest."
  end

  BUDGET_OUTFLOWS = %i[rent loan_payment food transport fun savings].freeze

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

  # --- Compare cities (display only; the numbers come from CityComparison) ---

  # A value in the comparison table, like "$24,922", "19.4%" or "11.7 months".
  def comparison_value_text(row, value)
    return "Data coming soon" if value.nil?

    case row.unit
    when :dollars then money_or_soon(value)
    when :points then percent_or_soon(value, 1)
    when :months then "#{number_with_precision(value, precision: 1)} months"
    end
  end

  # One cell for city A or B: the value, plus a word like "Affordable".
  def comparison_cell(row, side)
    value = row.public_send(side)
    label = row.public_send(:"#{side}_label")
    return label if value.nil? && label
    return "Data coming soon" if value.nil?
    return comparison_value_text(row, value) unless label

    safe_join([
      comparison_value_text(row, value),
      " ",
      content_tag(:span, label, class: "ml-1.5 whitespace-nowrap rounded-full border-2 border-current px-2 py-px text-[0.8rem] font-extrabold")
    ])
  end

  # "$7,364 less", "2.8 points more" or "Same" (B compared with A).
  def comparison_difference_main(row)
    case row.status
    when :unknown then return "Data coming soon"
    when :not_comparable then return "n/a"
    end

    amount = row.difference.abs
    text = case row.unit
    when :dollars then (amount.round == 0) ? nil : number_to_currency(amount, precision: 0)
    when :points then ((amount * 100).round(1) == 0) ? nil : "#{number_with_precision(amount * 100, precision: 1)} points"
    when :months then (amount.round(1) == 0) ? nil : "#{number_with_precision(amount, precision: 1)} months"
    end
    return "Same" if text.nil?

    "#{text} #{row.difference.positive? ? "more" : "less"}"
  end

  # The Difference column: the main text, and the percent change for dollar rows.
  def comparison_difference(row)
    main = comparison_difference_main(row)
    return main unless row.unit == :dollars && row.status == :ok && !row.change.nil? && main != "Same"

    safe_join([main, " ", content_tag(:small, "#{percent_or_soon(row.change.abs, 1)} #{row.difference.positive? ? "more" : "less"}", class: "block text-[0.85rem] font-semibold opacity-80")])
  end

  # "IL charges about 4.95% state income tax." or "TX has no state income tax."
  def state_tax_note(city)
    return "#{city.state}: state income tax is Data coming soon." if city.state_income_tax_rate.nil?
    return "#{city.state} has no state income tax." if city.state_income_tax_rate.zero?

    rate = number_to_percentage(city.state_income_tax_rate * 100, precision: 2, strip_insignificant_zeros: true)
    "#{city.state} charges about #{rate} state income tax."
  end

  # The one or two sentence takeaway under the table.
  def comparison_takeaway(comparison, city_a, city_b)
    gap = comparison.biggest_gap

    if gap
      sentence = safe_join([
        content_tag(:strong, "Biggest gap: #{gap.label.downcase}."),
        " In #{city_b.display_name} it is #{comparison_difference_main(gap).downcase} than in #{city_a.display_name}."
      ])
      note = comparison.state_rates_differ? ? content_tag(:small, "#{state_tax_note(city_a)} #{state_tax_note(city_b)}", class: "mt-1.5 block text-[0.9rem] text-muted") : nil
      safe_join([sentence, " ", note])
    elsif comparison.similar?
      "These two cities look the same for this job."
    else
      "Data coming soon"
    end
  end
end
