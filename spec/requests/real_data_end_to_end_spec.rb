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
      expect(budget.monthly_savings.round(2)).to eq 931.88
      expect(budget.money_left.round(2)).to eq 1_945.06
      expect(results_for(chicago).safety_net.months_to_build.round(2)).to eq 10.74
    end

    it "matches the hand-computed numbers for Austin" do
      budget = budget_for(austin)

      expect(results_for(austin).monthly_take_home.round(2)).to eq 6_474.63
      expect(budget.total_expenses.round(2)).to eq 3_316.60
      expect(budget.monthly_savings.round(2)).to eq 971.20
      expect(budget.money_left.round(2)).to eq 2_186.84
      expect(results_for(austin).safety_net.months_to_build.round(2)).to eq 10.24
    end

    it "has no utilities line, and says rent includes basic utilities" do
      names = budget_for(chicago).lines.map(&:name)

      expect(names).to include("Rent (includes basic utilities)")
      expect(names).not_to include("Utilities")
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

    it "shows the gap on the compare page" do
      get compare_path
      takeaway = doc.at_css("turbo-frame#comparison [aria-live='polite']").text.squish
      taxes_row = doc.css("turbo-frame#comparison tbody tr")[1].css("th, td").map { |cell| cell.text.squish }

      expect(takeaway).to start_with "Biggest gap: total taxes. In Austin, TX it is $5,745 less than in Chicago, IL."
      expect(taxes_row[1..]).to eq ["$25,940", "$20,194", "$5,745 less 22.1% less"]
    end
  end
end
