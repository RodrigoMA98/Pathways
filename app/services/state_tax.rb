# State income tax: a simplified estimate. One flat rate from the cities table
# times gross pay. Real state taxes have brackets and deductions.
#
# Takes plain numbers (yearly gross pay, rate like 0.0495 for 4.95%).
# The amount is exact (BigDecimal, not rounded). If gross or rate is unknown
# (nil), the tax is nil.
class StateTax
  def initialize(gross, rate)
    parsed_gross = BigDecimal(gross.to_s, exception: false)
    parsed_rate = BigDecimal(rate.to_s, exception: false)
    @gross = parsed_gross && [parsed_gross, 0].max
    @rate = parsed_rate && [parsed_rate, 0].max
  end

  # Flat rate times gross pay.
  def tax
    return if @gross.nil? || @rate.nil?

    @gross * @rate
  end
end
