require "rails_helper"

# Uses the REAL seeded data (no pinned numbers). The expected values were
# computed independently by hand from the CLAUDE.md tax rules.
RSpec.describe "Real data end to end", type: :request do
  before { load Rails.root.join("db/seeds.rb") }

  let(:doc) { Nokogiri::HTML(response.body) }
  let(:nurse) { Career.find_by!(slug: "registered-nurse") }
  let(:chicago) { City.find_by!(slug: "chicago") }
  let(:austin) { City.find_by!(slug: "austin") }

  def results_for(city)
    SimulatorChoices.new({career_id: nurse.id, city_id: city.id}).results
  end

  def take_home_for(city)
    TakeHome.new(results_for(city).annual_salary, city.state_income_tax_rate)
  end

  describe "nurse in Chicago" do
    it "uses the real inputs" do
      expect(nurse.salary_for(chicago)).to have_attributes(amount: 100_490, local: true)
      expect(chicago.rent_1br_monthly).to eq 1_581
      expect(chicago.state_income_tax_rate).to eq 0.0495
    end

    it "computes the taxes and take-home" do
      take_home = take_home_for(chicago)
      results = results_for(chicago)

      expect(take_home.federal.round(2)).to eq 13_277.80
      expect(take_home.payroll.round(2)).to eq 7_687.49
      expect(take_home.state.round(2)).to eq 4_974.26
      expect(results.total_taxes.round(2)).to eq 25_939.54
      expect(results.annual_take_home.round(2)).to eq 74_550.46
      expect(results.monthly_take_home.round(2)).to eq 6_212.54
      expect(results.rent_share.round(3)).to eq 0.189
      expect(results.left_after_rent.round(2)).to eq 55_578.46
      expect(results.average_federal_rate.round(3)).to eq 0.132
      expect(results.top_bracket_rate).to eq 0.22
    end

    it "shows those numbers on the simulator page" do
      get root_path
      text = doc.at_css("turbo-frame#results").text.squish

      expect(text).to include("Salary: $100,490 a year")
      expect(text).to include("$6,213")
      expect(text).to include("Rent is $1,581 a month. That takes 18.9% of your salary.")
      expect(text).to include("Affordable")
      expect(text).to include("$55,578")
      expect(text).to include("13.2%")
      expect(text).to include("22%")
    end
  end

  describe "nurse in Austin" do
    it "uses the real inputs" do
      expect(nurse.salary_for(austin)).to have_attributes(amount: 97_890, local: true)
      expect(austin.rent_1br_monthly).to eq 1_562
      expect(austin.state_income_tax_rate).to eq 0
    end

    it "computes the taxes and take-home" do
      take_home = take_home_for(austin)
      results = results_for(austin)

      expect(take_home.federal.round(2)).to eq 12_705.80
      expect(take_home.payroll.round(2)).to eq 7_488.59
      expect(take_home.state).to eq 0
      # Payroll is exactly 7,488.585, so these three land on a half cent. The code
      # keeps the exact amount and rounds half up when shown. The hand-computed
      # values were 20,194.38, 77,695.61 and 58,951.61 (rounded half down).
      expect(results.total_taxes).to eq BigDecimal("20194.385")
      expect(results.annual_take_home).to eq BigDecimal("77695.615")
      expect(results.left_after_rent).to eq BigDecimal("58951.615")
    end
  end

  describe "monthly budget and safety net (nurse, $40,000 loan at 6.52%, 15% savings, 3 months)" do
    def budget_for(city) = results_for(city).budget

    it "matches the hand-computed numbers for Chicago" do
      budget = budget_for(chicago)

      expect(results_for(chicago).monthly_take_home.round(2)).to eq 6_212.54
      expect(budget.total_expenses.round(2)).to eq 3_335.60
      # Savings are 15% of the pre-tax salary: 100,490 x 15% / 12 = 1,256.125 (an exact half cent).
      expect(budget.monthly_savings).to eq BigDecimal("1256.125")
      expect(budget.money_left.round(2)).to eq 1_620.81
      expect(results_for(chicago).safety_net.months_to_build.round(2)).to eq 7.97
    end

    it "matches the hand-computed numbers for Austin" do
      budget = budget_for(austin)

      expect(results_for(austin).monthly_take_home.round(2)).to eq 6_474.63
      expect(budget.total_expenses.round(2)).to eq 3_316.60
      expect(budget.monthly_savings).to eq BigDecimal("1223.625") # 97,890 x 15% / 12
      expect(budget.money_left.round(2)).to eq 1_934.41
      expect(results_for(austin).safety_net.months_to_build.round(2)).to eq 8.13
    end

    it "has no utilities line, and says rent includes basic utilities" do
      names = budget_for(chicago).lines.map(&:name)

      expect(names).to include("Rent (includes basic utilities)")
      expect(names).not_to include("Utilities")
    end
  end

  describe "salary bar and student loan ($40,000 at 6.52% over 10 years)" do
    def bar_for(city) = results_for(city).breakdown.parts

    def bar_amounts(city) = bar_for(city).to_h { |part| [part.key, part.amount.round(2).to_f] }

    it "has the loan numbers from StudentLoan" do
      results = results_for(chicago)

      expect(results.monthly_loan_payment.round(2)).to eq 454.60
      expect((results.monthly_loan_payment * 12).round(2)).to eq 5_455.19
      expect(results.loan_total_repaid.round(2)).to eq 54_551.89
      expect(results.loan_total_interest.round(2)).to eq 14_551.89
    end

    it "orders the Chicago bar from smallest to largest, with left after rent and loan last" do
      expect(bar_amounts(chicago)).to eq(
        state_tax: 4_974.26, student_loan: 5_455.19, payroll_tax: 7_687.49,
        federal_tax: 13_277.80, rent: 18_972.00, left_after_rent: 50_123.27
      )
      expect(bar_for(chicago).map { |part| (part.share * 100).round(1).to_f }).to eq [5.0, 5.4, 7.7, 13.2, 18.9, 49.9]
    end

    it "keeps the $0 state tax in the Austin bar, first, with 0 width" do
      expect(bar_amounts(austin)).to eq(
        state_tax: 0.0, student_loan: 5_455.19, payroll_tax: 7_488.59,
        federal_tax: 12_705.80, rent: 18_744.00, left_after_rent: 53_496.43
      )
      expect(bar_for(austin).first.bar_share).to eq 0
    end

    it "shows the bar legend and the loan card on the page" do
      get root_path
      legend = doc.css("turbo-frame#results ul li").map { |item| item.text.squish }
      card = doc.at_css("turbo-frame#results [aria-labelledby='student-loan-heading']").text.squish

      expect(legend).to eq [
        "State tax $4,974 5%", "Student loan $5,455 5%", "Payroll tax $7,687 8%",
        "Federal tax $13,278 13%", "Rent $18,972 19%", "Left after rent and loan $50,123 50%"
      ]
      expect(card).to eq "Student loan Borrowing $40,000 at 6.52% over 10 years: $455 a month, " \
        "$54,552 total repaid, $14,552 of that is interest."
    end
  end

  describe "Chicago vs Austin" do
    it "has total taxes as the biggest gap" do
      choices = ComparisonChoices.new
      comparison = CityComparison.new(choices.choices_a.results, choices.choices_b.results)

      expect(comparison.biggest_gap.key).to eq :total_taxes
      row = comparison.rows.find { |r| r.key == :total_taxes }
      expect(row.difference.round(2)).to eq(-5_745.16)
      expect(row.change.round(3)).to eq(-0.221)
    end

    it "compares the time to build the safety net: 7.97 vs 8.13 months" do
      choices = ComparisonChoices.new
      row = CityComparison.new(choices.choices_a.results, choices.choices_b.results).rows.find { |r| r.key == :time_to_build }

      expect([row.a.round(2).to_f, row.b.round(2).to_f]).to eq [7.97, 8.13]
    end

    it "shows the gap on the compare page" do
      get compare_path
      takeaway = doc.at_css("turbo-frame#comparison [aria-live='polite']").text.squish
      taxes_row = doc.css("turbo-frame#comparison tbody tr")[1].css("th, td").map { |cell| cell.text.squish }

      expect(takeaway).to start_with "Biggest gap: total taxes. In Austin, TX it is $5,745 less than in Chicago, IL."
      expect(taxes_row[1..]).to eq ["$25,940", "$20,194", "$5,745 less 22.1% less"]
    end
  end
end
