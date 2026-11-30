# Is the rent affordable? A common rule says rent should be 30% of pay or less.
# This turns rent and pay into a share, a plain-words label and an icon name.
#
# Takes plain numbers (yearly gross pay, one bedroom rent per month).
# Amounts are exact (BigDecimal, not rounded), so exactly 30% and exactly 50%
# land on the right side. If gross or rent is unknown (nil), or gross is 0
# (a share of nothing cannot be figured), the share, label and icon are nil.
class RentAffordability
  AFFORDABLE_LIMIT = BigDecimal("0.30") # 30% of gross or less
  COST_BURDENED_LIMIT = BigDecimal("0.50") # over 30% up to 50%; above that is severe

  def initialize(gross, monthly_rent)
    parsed_gross = BigDecimal(gross.to_s, exception: false)
    parsed_rent = BigDecimal(monthly_rent.to_s, exception: false)
    @gross = parsed_gross && [parsed_gross, 0].max
    @monthly_rent = parsed_rent && [parsed_rent, 0].max
  end

  # Rent for one month, as given.
  attr_reader :monthly_rent

  # Rent for the whole year (12 months).
  def annual_rent
    return if @monthly_rent.nil?

    @monthly_rent * 12
  end

  # Share of gross pay that goes to rent (annual rent / gross).
  def rent_share
    return if @gross.nil? || @gross.zero? || annual_rent.nil?

    annual_rent / @gross
  end

  def label
    return if rent_share.nil?

    if rent_share <= AFFORDABLE_LIMIT
      "Affordable"
    elsif rent_share <= COST_BURDENED_LIMIT
      "Cost-burdened"
    else
      "Severely burdened"
    end
  end

  # An icon name for the label. The view turns it into a symbol.
  def icon
    {"Affordable" => "check", "Cost-burdened" => "warning", "Severely burdened" => "cross"}[label]
  end
end
