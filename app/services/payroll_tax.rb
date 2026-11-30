# Payroll taxes (Social Security and Medicare), employee share, tax year 2026.
# These pay for Social Security and Medicare. They come out of every paycheck.
#
# Takes a plain number (yearly gross pay). Amounts are exact (BigDecimal, not
# rounded). Unknown (nil) gross gives nil.
class PayrollTax
  SOCIAL_SECURITY_RATE = BigDecimal("0.062")
  SOCIAL_SECURITY_WAGE_CAP = BigDecimal(184500) # pay above this adds no Social Security tax
  MEDICARE_RATE = BigDecimal("0.0145")
  ADDITIONAL_MEDICARE_RATE = BigDecimal("0.009")
  ADDITIONAL_MEDICARE_THRESHOLD = BigDecimal(200000) # extra Medicare tax only on pay above this

  def initialize(gross)
    parsed = BigDecimal(gross.to_s, exception: false)
    @gross = parsed && [parsed, 0].max
  end

  # 6.2% of pay, up to the wage cap.
  def social_security
    return if @gross.nil?

    [@gross, SOCIAL_SECURITY_WAGE_CAP].min * SOCIAL_SECURITY_RATE
  end

  # 1.45% of all pay.
  def medicare
    return if @gross.nil?

    @gross * MEDICARE_RATE
  end

  # Extra 0.9% on pay above 200,000 only.
  def additional_medicare
    return if @gross.nil?

    [@gross - ADDITIONAL_MEDICARE_THRESHOLD, 0].max * ADDITIONAL_MEDICARE_RATE
  end

  def total
    return if @gross.nil?

    social_security + medicare + additional_medicare
  end
end
