require "rails_helper"

# Stand-ins for SimulatorResults with plain numbers, to test ranking on its own.
FakeFund = Struct.new(:months_to_build, :months, :saving_nothing) do
  def not_saving? = saving_nothing
end
FakeResults = Struct.new(:annual_salary, :total_taxes, :monthly_take_home, :annual_rent, :left_after_rent,
  :rent_share, :rent_label, :safety_net, :state_rate)

RSpec.describe CityComparison do
  def results_for(gross:, state_rate:, rent:, savings: 15)
    SimulatorResults.new(
      gross: gross, state_rate: state_rate, monthly_rent: rent, borrow: 40_000, savings_percent: savings,
      loan_rate: 0.0652, loan_years: 10, fixed_costs: {food: 600, utilities: 200, transport: 300, fun: 400},
      safety_net_months: 3
    )
  end

  def chicago(**overrides) = results_for(gross: 97_550, state_rate: 0.0495, rent: 1_581, **overrides)

  def austin(**overrides) = results_for(gross: 89_000, state_rate: 0, rent: 1_650, **overrides)

  def cents(value) = value.round(2).to_f

  def fake(salary: 100, taxes: 10, take_home: 50, rent: 20, left: 30, share: 0.2)
    fund = FakeFund.new(10, 3, false)
    FakeResults.new(salary, taxes, take_home, rent, left, share, "Affordable", fund, 0.05)
  end

  describe "nurse in Chicago vs Austin ($40,000 loan, 15% savings, 3 months)" do
    subject(:comparison) { described_class.new(chicago, austin) }

    let(:rows) { comparison.rows.index_by(&:key) }

    it "has seven rows in order" do
      expect(comparison.rows.map(&:label)).to eq [
        "Salary", "Total taxes", "Take-home pay", "Rent", "Left after rent",
        "Rent share of salary", "Time to build safety net"
      ]
    end

    it "compares salary" do
      expect([rows[:salary].a, rows[:salary].b, rows[:salary].difference]).to eq [97_550, 89_000, -8_550]
    end

    it "compares total taxes: 24,922.30 vs 17,558.50" do
      expect(cents(rows[:total_taxes].a)).to eq 24_922.30
      expect(cents(rows[:total_taxes].b)).to eq 17_558.50
      expect(cents(rows[:total_taxes].difference)).to eq(-7_363.80)
    end

    it "compares monthly take-home: 6,052.31 vs 5,953.46" do
      expect(cents(rows[:take_home].a)).to eq 6_052.31
      expect(cents(rows[:take_home].b)).to eq 5_953.46
    end

    it "compares yearly rent" do
      expect([rows[:rent].a, rows[:rent].b, rows[:rent].difference]).to eq [18_972, 19_800, 828]
    end

    it "compares left after rent: 53,655.70 vs 51,641.50" do
      expect(cents(rows[:left_after_rent].a)).to eq 53_655.70
      expect(cents(rows[:left_after_rent].b)).to eq 51_641.50
      expect(cents(rows[:left_after_rent].difference)).to eq(-2_014.20)
    end

    it "compares rent share, 19.4% vs 22.2%, with the affordability label" do
      expect(rows[:rent_share].a.round(3).to_f).to eq 0.194
      expect(rows[:rent_share].b.round(3).to_f).to eq 0.222
      expect([rows[:rent_share].a_label, rows[:rent_share].b_label]).to eq %w[Affordable Affordable]
    end

    it "compares time to build the safety net: 11.7 vs 12.1 months" do
      expect(rows[:time_to_build].a.round(1).to_f).to eq 11.7
      expect(rows[:time_to_build].b.round(1).to_f).to eq 12.1
      expect(rows[:time_to_build].note).to eq "3 months of expenses"
      expect(rows[:time_to_build].unit).to eq :months
    end

    it "shows the percent change for the main rows" do
      expect(rows[:salary].change.round(3).to_f).to eq(-0.088)
      expect(rows[:rent].change.round(3).to_f).to eq 0.044
    end

    it "marks every row as ok" do
      expect(comparison.rows.map(&:status).uniq).to eq [:ok]
    end

    it "picks total taxes as the biggest gap, at -29.5%" do
      gap = comparison.biggest_gap

      expect(gap.key).to eq :total_taxes
      expect(gap.change.round(3).to_f).to eq(-0.295)
    end

    it "is not similar, and the states differ" do
      expect(comparison.similar?).to be false
      expect(comparison.state_rates_differ?).to be true
    end
  end

  describe "the same city on both sides" do
    subject(:comparison) { described_class.new(chicago, chicago) }

    it "has no biggest gap and looks the same" do
      expect(comparison.biggest_gap).to be_nil
      expect(comparison.similar?).to be true
    end

    it "has zero differences and zero change" do
      expect(comparison.rows.map(&:difference)).to all(eq 0)
      expect(comparison.rows.map(&:change)).to all(eq 0)
    end

    it "has the same state tax rate on both sides" do
      expect(comparison.state_rates_differ?).to be false
    end
  end

  describe "a nil salary in one city" do
    subject(:comparison) { described_class.new(chicago, austin(gross: nil)) }

    let(:rows) { comparison.rows.index_by(&:key) }

    it "marks rows that need the salary as unknown, with no difference" do
      %i[salary total_taxes take_home left_after_rent rent_share time_to_build].each do |key|
        expect(rows[key].status).to eq(:unknown), "expected #{key} to be unknown"
        expect(rows[key].difference).to be_nil
        expect(rows[key].change).to be_nil
      end
    end

    it "still compares rent, which does not need the salary" do
      expect(rows[:rent].status).to eq :ok
      expect(rows[:rent].difference).to eq 828
    end

    it "skips unknown rows when picking the biggest gap" do
      expect(comparison.biggest_gap.key).to eq :rent
    end

    it "has no comparison at all when both salaries are nil" do
      comparison = described_class.new(chicago(gross: nil, rent: nil), austin(gross: nil, rent: nil))

      expect(comparison.biggest_gap).to be_nil
      expect(comparison.similar?).to be false
      expect(comparison.rows.map(&:status).uniq).to eq [:unknown]
    end
  end

  describe "savings of 0" do
    subject(:comparison) { described_class.new(chicago(savings: 0), austin(savings: 0)) }

    let(:row) { comparison.rows.find { |r| r.key == :time_to_build } }

    it "says No savings for time to build, with no value or difference" do
      expect([row.a, row.b, row.difference]).to all(be_nil)
      expect([row.a_label, row.b_label]).to eq ["No savings", "No savings"]
    end

    it "is not comparable, not unknown" do
      expect(row.status).to eq :not_comparable
    end

    it "does not use that row for the biggest gap" do
      expect(comparison.biggest_gap.key).not_to eq :time_to_build
    end

    it "says No savings only for the city with no savings" do
      row = described_class.new(chicago, austin(savings: 0)).rows.last

      expect(row.a_label).to be_nil
      expect(row.b_label).to eq "No savings"
      expect(row.a.round(1).to_f).to eq 11.7
      expect(row.b).to be_nil
      expect(row.status).to eq :not_comparable
    end
  end

  describe "a negative left after rent" do
    let(:broke) { results_for(gross: 62_000, state_rate: 0, rent: 5_000) }

    it "keeps the true negative amount" do
      row = described_class.new(chicago, broke).rows.find { |r| r.key == :left_after_rent }

      expect(cents(row.b)).to eq(-8_003.0)
      expect(cents(row.difference)).to eq(-61_658.70)
    end

    it "uses the size of A when A is negative, so the change points the same way as the difference" do
      row = described_class.new(broke, chicago).rows.find { |r| r.key == :left_after_rent }

      expect(row.difference).to be > 0
      expect(row.change).to be > 0
      expect(row.change.round(1).to_f).to eq 7.7 # 61,658.70 / 8,003
    end

    it "can be the biggest gap" do
      expect(described_class.new(broke, chicago).biggest_gap.key).to eq :left_after_rent
    end
  end

  describe "picking the biggest gap" do
    it "ignores rows where A is zero" do
      comparison = described_class.new(fake(salary: 0), fake(salary: 100))

      expect(comparison.rows.first.change).to be_nil
      expect(comparison.biggest_gap).to be_nil
    end

    it "needs a change of more than 0.5%" do
      expect(described_class.new(fake(salary: 1_000), fake(salary: 1_005)).biggest_gap).to be_nil
      expect(described_class.new(fake(salary: 1_000), fake(salary: 1_006)).biggest_gap.key).to eq :salary
    end

    it "treats exactly 0.5% as no gap" do
      comparison = described_class.new(fake(salary: 1_000), fake(salary: 1_005))

      expect(comparison.similar?).to be true
    end

    it "goes to the earlier row on a tie" do
      comparison = described_class.new(fake(salary: 100, rent: 100), fake(salary: 110, rent: 110))

      expect(comparison.biggest_gap.key).to eq :salary
    end

    it "picks the largest percent change, not the largest dollar change" do
      # salary +10% ($10), rent +50% ($10): the percent is bigger for rent
      comparison = described_class.new(fake(salary: 100, rent: 20), fake(salary: 110, rent: 30))

      expect(comparison.biggest_gap.key).to eq :rent
    end
  end

  describe "state income tax rates" do
    it "differ between Illinois and Texas" do
      expect(described_class.new(chicago, austin).state_rates_differ?).to be true
    end

    it "do not differ for the same state rate" do
      expect(described_class.new(chicago, chicago(gross: 80_000)).state_rates_differ?).to be false
    end

    it "do not count when a rate is unknown" do
      expect(described_class.new(chicago, austin(state_rate: nil)).state_rates_differ?).to be false
    end
  end
end
