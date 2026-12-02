require "rails_helper"

RSpec.describe "Simulator", type: :request do
  before { load_seeds_with_pinned_numbers }

  let(:doc) { Nokogiri::HTML(response.body) }

  it "shows the default choices and numbers" do
    get root_path

    expect(response).to have_http_status(:ok)
    expect(doc.at_css("#results-heading").text).to eq "Registered nurse in Chicago, IL"
    expect(response.body).to include("$97,550")
    expect(doc.at_css("#career option[selected]").text).to eq "Registered nurse"
    expect(doc.at_css("#city option[selected]").text).to eq "Chicago, IL"
    expect(doc.at_css("#education option[selected]").text).to eq "Bachelor's degree"
  end

  it "labels every control and has no submit button" do
    get root_path

    %w[career city education borrow savings months].each do |id|
      expect(doc.at_css("label[for='#{id}']")).to be_present, "missing label for #{id}"
    end
    expect(doc.css("form input[type=submit], form button")).to be_empty
  end

  it "sets up the sliders" do
    get root_path

    expect(doc.at_css("#borrow").attributes.slice("min", "max", "step", "value").transform_values(&:value))
      .to eq("min" => "0", "max" => "100000", "step" => "5000", "value" => "40000")
    expect(doc.at_css("#savings").attributes.slice("min", "max", "step", "value").transform_values(&:value))
      .to eq("min" => "0", "max" => "30", "step" => "5", "value" => "15")
    expect(doc.at_css("#months").attributes.slice("min", "max", "step", "value").transform_values(&:value))
      .to eq("min" => "1", "max" => "6", "step" => "1", "value" => "3")
  end

  it "says savings are a share of salary before taxes, with a 0 to 30 slider that starts at 15" do
    get root_path

    expect(doc.at_css("#savings-help").text).to eq "Share of your salary before taxes that you save. The course suggests about 15% for retirement."
    slider = doc.at_css("input#savings")
    expect([slider["min"], slider["max"], slider["value"]]).to eq %w[0 30 15]
  end

  it "shows the real loan rate and years from assumptions under the borrow slider" do
    get root_path

    expect(doc.at_css("#borrow-help").text).to eq "Paid back over 10 years at 6.52% (sample)."
  end

  it "changes the loan help line when the assumptions change" do
    Assumption.find_by!(key: "loan_years").update!(value: 15)
    Assumption.find_by!(key: "loan_rate").update!(value: 0.05)

    get root_path

    expect(doc.at_css("#borrow-help").text).to eq "Paid back over 15 years at 5.00% (sample)."
  end

  it "puts each education level's typical borrow amount on its option" do
    get root_path

    amounts = doc.css("#education option").to_h { |option| [option.text, option["data-borrow"]] }
    expect(amounts["Master's degree"]).to eq "70000"
    expect(amounts["High school diploma"]).to eq "0"
  end

  it "updates the results card in a Turbo Frame from the URL params" do
    get root_path

    expect(doc.at_css("form")["data-turbo-frame"]).to eq "results"
    expect(doc.at_css("turbo-frame#results #results-heading")).to be_present
  end

  it "uses the URL params" do
    electrician = Career.find_by!(name: "Electrician")
    denver = City.find_by!(slug: "denver")

    get root_path, params: {career_id: electrician.id, city_id: denver.id, borrow: 15_000, savings: 25, months: 6}

    expect(doc.at_css("#results-heading").text).to eq "Electrician in Denver, CO"
    expect(response.body).to include("$66,000", "$1,800", "$15,000")
    expect(doc.at_css("#savings")["value"]).to eq "25"
    expect(doc.at_css("#months")["value"]).to eq "6"
  end

  describe "results cards" do
    def results_text
      doc.at_css("turbo-frame#results").text.squish
    end

    it "shows the nurse in Chicago numbers" do
      get root_path

      expect(results_text).to include("Monthly take-home")
      expect(results_text).to include("$6,052")
      expect(results_text).to include("Salary: $97,550 a year")
      expect(results_text).to include("On paper, that salary looks like $8,129 a month. After taxes you take home $6,052.")
      expect(results_text).to include("Affordable")
      expect(results_text).to include("Rent is $1,581 a month. That takes 19.4% of your salary.")
      expect(results_text).to include("12.9%")
      expect(results_text).to include("22%")
      expect(results_text).to include("$53,656")
      expect(results_text).to include("$4,471")
    end

    describe "compare button" do
      it "opens the Compare cities page with the current choices" do
        electrician = Career.find_by!(name: "Electrician")
        denver = City.find_by!(slug: "denver")

        get root_path, params: {career_id: electrician.id, city_id: denver.id, borrow: 15_000, savings: 25, months: 6}

        link = doc.at_css("turbo-frame#results a")
        expect(link.text).to eq "Compare this job in two cities"
        expect(link["data-turbo-frame"]).to eq "_top"
        expect(URI(link["href"]).path).to eq "/compare"
        expect(Rack::Utils.parse_query(URI(link["href"]).query)).to include(
          "career_id" => electrician.id.to_s, "city_a_id" => denver.id.to_s,
          "borrow" => "15000", "savings" => "25", "months" => "6"
        )
      end
    end

    describe "safety net" do
      let(:card) { doc.at_css("turbo-frame#results [aria-labelledby='safety-net-heading']") }
      let(:card_text) { card.text.squish }
      let(:dots) { card.css("#safety-net-dots span") }

      it "shows the nurse's safety net with the default $40,000 loan" do
        get root_path

        expect(card_text).to include("About 8 months to save 3 months of expenses.")
        expect(card_text).to include("Goal: $10,007 saved. You save $1,219 a month.")
        expect(dots.size).to eq 8
        expect(card_text).to include("Each dot is one month of saving: about 8 months in all.")
        expect(card_text).not_to include("Heads up")
      end

      it "hides the dots from screen readers" do
        get root_path

        expect(card.at_css("#safety-net-dots")["aria-hidden"]).to eq "true"
      end

      it "shows about 7 months with no loan" do
        get root_path, params: {borrow: 0}

        expect(card_text).to include("About 7 months to save 3 months of expenses.")
        expect(card_text).to include("Goal: $8,643 saved.")
        expect(dots.size).to eq 7
      end

      it "follows the safety net months slider" do
        get root_path, params: {months: 1}
        expect(card_text).to include("About 3 months to save 1 month of expenses.")
      end

      it "handles 6 months" do
        get root_path, params: {months: 6}

        expect(card_text).to include("About 16 months to save 6 months of expenses.")
        expect(dots.size).to eq 16
      end

      it "says the safety net never gets built when savings is 0" do
        get root_path, params: {savings: 0}

        expect(card_text).to include("You are not saving anything right now, so the safety net never gets built.")
        expect(card_text).not_to match(/NaN|Infinity/)
        expect(dots).to be_empty
      end

      it "adds a note when the plan is over budget" do
        City.find_by!(slug: "chicago").update!(rent_1br_monthly: 5_000)

        get root_path

        expect(card_text).to include("this plan may not be realistic as set")
      end

      it "shows Data coming soon when something is unknown" do
        Assumption.find_by!(key: "food").delete

        get root_path

        expect(card_text).to include("Data coming soon")
        expect(dots).to be_empty
      end
    end

    describe "monthly budget" do
      let(:rows) do
        doc.css("turbo-frame#results [aria-labelledby='budget-heading'] tbody tr").map { |row| row.text.squish }
      end

      it "lists each line with its monthly dollars and share of take-home" do
        get root_path

        expect(rows).to eq [
          "Take-home pay $6,052 100%", "Rent (includes basic utilities) -$1,581 26%", "Student loan payment -$455 8%",
          "Food -$600 10%", "Transportation -$300 5%", "Fun -$400 7%",
          "Savings -$1,219 20%", "Money left On track $1,497 25%"
        ]
        expect(results_text).not_to include("Your spending and savings are more than your take-home pay.")
      end

      it "uses real table headers" do
        get root_path

        headers = doc.css("turbo-frame#results [aria-labelledby='budget-heading'] thead th[scope='col']").map(&:text)
        expect(headers).to eq ["Item", "Per month", "Share of take-home"]
      end

      it "has no loan payment when nothing is borrowed" do
        get root_path, params: {borrow: 0}

        expect(rows).to include("Student loan payment $0 0%")
        expect(rows.last).to eq "Money left On track $1,952 32%"
      end

      it "follows the savings slider and the assumptions table" do
        Assumption.find_by!(key: "food").update!(value: 1_000)

        get root_path, params: {savings: 20}

        expect(rows).to include("Food -$1,000 17%")
        expect(rows).to include("Savings -$1,626 27%")
      end

      it "warns when spending and savings are more than take-home pay" do
        City.find_by!(slug: "chicago").update!(rent_1br_monthly: 5_000)

        get root_path

        expect(rows.last).to start_with("Money left Over budget -$")
        expect(results_text).to include("Your spending and savings are more than your take-home pay.")
      end

      it "shows Data coming soon when a fixed cost is missing" do
        Assumption.find_by!(key: "food").delete

        get root_path

        budget = doc.at_css("turbo-frame#results [aria-labelledby='budget-heading']")
        expect(budget.text.squish).to include("Data coming soon")
        expect(budget.css("table")).to be_empty
      end

      it "shows Data coming soon when the loan rate is missing" do
        Assumption.find_by!(key: "loan_rate").delete

        get root_path

        expect(doc.at_css("turbo-frame#results [aria-labelledby='budget-heading']").text).to include("Data coming soon")
        expect(doc.at_css("#borrow-help").text).to eq "Loan terms: Data coming soon"
      end
    end

    describe "salary bar" do
      let(:bar) { doc.at_css("turbo-frame#results [role='img']") }

      it "describes the bar for screen readers" do
        get root_path

        expect(bar["aria-label"]).to eq "Bar showing one year of salary split into: State tax $4,829, " \
          "Student loan $5,455, Payroll tax $7,463, Federal tax $12,631, Rent $18,972, Left after rent and loan $48,201"
      end

      it "draws six segments, smallest to largest, whose widths come from the service" do
        get root_path

        widths = bar.css("div").pluck("style")
        expect(widths).to eq ["width: 4.95%", "width: 5.59%", "width: 7.65%", "width: 12.95%", "width: 19.45%", "width: 49.41%"]
      end

      it "labels segments of about 5% or more, with a compact label under 7% wide" do
        get root_path

        labels = bar.css(".seg-label")
        expect(labels.map { |label| label.text.strip }).to eq ["5%", "6%", "8%", "13%", "19%", "49%"]
        expect(labels.map { |label| label["class"].include?("seg-label-compact") }).to eq [true, true, false, false, false, false]
        expect(bar.css("div").map { |segment| segment["class"][/seg-[a-z-]+/] })
          .to eq %w[seg-state-tax seg-student-loan seg-payroll-tax seg-federal-tax seg-rent seg-left-after-rent]
      end

      it "has a legend with each part's name, dollars and percent" do
        get root_path

        legend = doc.css("turbo-frame#results ul li").map { |item| item.text.squish }
        expect(legend).to eq [
          "State tax $4,829 5%", "Student loan $5,455 6%", "Payroll tax $7,463 8%",
          "Federal tax $12,631 13%", "Rent $18,972 19%", "Left after rent and loan $48,201 49%"
        ]
      end

      it "keeps a $0 student loan in the legend and bar with 0 width when nothing is borrowed" do
        get root_path, params: {borrow: 0}

        legend = doc.css("turbo-frame#results ul li").map { |item| item.text.squish }
        expect(legend.first).to eq "Student loan $0 0%"
        expect(bar.css("div").first["style"]).to eq "width: 0.00%"
        expect(bar.css(".seg-label").map { |label| label.text.strip }).not_to include("0%")
        expect(legend.last).to eq "Left after rent and loan $53,656 55%"
      end

      it "says percentages are rounded" do
        get root_path

        expect(results_text).to include("Percentages are rounded.")
      end

      it "has a text summary" do
        get root_path

        expect(results_text).to include("Out of every $100 you earn, about $13 goes to federal tax, " \
          "$8 to payroll tax, $5 to state tax, $19 to rent and $6 to your student loan. That leaves about $49.")
      end

      it "leaves the student loan out of the sentence when nothing is borrowed" do
        get root_path, params: {borrow: 0}

        expect(results_text).to include("$5 to state tax and $19 to rent. That leaves about $55.")
        expect(results_text).not_to include("to your student loan")
      end

      it "warns when rent is more than take-home pay and draws left after rent with 0 width" do
        City.find_by!(slug: "chicago").update!(rent_1br_monthly: 7_000)

        get root_path

        expect(results_text).to include("Your rent and student loan are more than your take-home pay.")
        expect(results_text).not_to include("Out of every $100")
        expect(bar.css("div").last["style"]).to eq "width: 0.00%"
        expect(bar.css(".seg-label")).to be_empty
        expect(results_text).to match(/Left after rent and loan -\$/)
      end

      it "says only rent when rent is more than take-home pay and nothing is borrowed" do
        City.find_by!(slug: "chicago").update!(rent_1br_monthly: 7_000)

        get root_path, params: {borrow: 0}

        expect(results_text).to include("Your rent is more than your take-home pay.")
        expect(results_text).not_to include("Your rent and student loan")
      end

      it "does not warn when rent fits and nothing is borrowed" do
        City.find_by!(slug: "chicago").update!(rent_1br_monthly: 5_500)

        get root_path, params: {borrow: 0}

        expect(results_text).not_to include("Your rent is more than your take-home pay.")
        expect(results_text).not_to include("Your rent and student loan are more than your take-home pay.")
      end

      it "warns when only the loan pushes spending over take-home pay" do
        City.find_by!(slug: "chicago").update!(rent_1br_monthly: 5_500)

        get root_path, params: {borrow: 100_000}

        expect(results_text).to include("Your rent and student loan are more than your take-home pay.")
      end

      it "shows Data coming soon when something is unknown" do
        City.update_all(rent_1br_monthly: nil)

        get root_path

        expect(doc.at_css("turbo-frame#results [aria-labelledby='breakdown-heading']").text.squish)
          .to include("Data coming soon")
        expect(bar).to be_nil
      end
    end

    describe "student loan card" do
      let(:card_text) { doc.at_css("turbo-frame#results [aria-labelledby='student-loan-heading']").text.squish }

      it "shows the amount, rate, years, monthly payment, total repaid and interest" do
        get root_path

        expect(card_text).to eq "Student loan Borrowing $40,000 at 6.52% over 10 years: $455 a month, " \
          "$54,552 total repaid, $14,552 of that is interest."
      end

      it "follows the borrow slider and the loan assumptions" do
        Assumption.find_by!(key: "loan_years").update!(value: 15)

        get root_path, params: {borrow: 20_000}

        expect(card_text).to include("Borrowing $20,000 at 6.52% over 15 years:")
      end

      it "says you are not borrowing when the amount is $0" do
        get root_path, params: {borrow: 0}

        expect(card_text).to eq "Student loan You are not borrowing for school."
      end

      it "shows Data coming soon when the loan rate is unknown" do
        Assumption.find_by!(key: "loan_rate").delete

        get root_path

        expect(card_text).to eq "Student loan Data coming soon"
      end
    end

    it "says what the left after rent card leaves out" do
      get root_path

      card = doc.at_css("turbo-frame#results [aria-labelledby='left-after-rent-heading']").text.squish
      expect(card).to include("Before your loan payment, food and other costs.")
      expect(card).to include("$53,656")
    end

    it "shows the rent label as text with an icon" do
      get root_path

      badge = doc.at_css("turbo-frame#results [aria-label='Rent check'] div.rounded-full")
      expect(badge.text.squish).to eq "\u2713 Affordable"
      expect(badge.at_css("[aria-hidden='true']")).to be_present
    end

    it "labels a high rent as Severely burdened" do
      City.find_by!(slug: "chicago").update!(rent_1br_monthly: 5_000)

      get root_path

      expect(results_text).to include("Severely burdened")
    end

    it "shows Data coming soon for unknown values" do
      WageEstimate.update_all(annual_median: nil)
      Career.update_all(median: nil)

      get root_path

      expect(response).to have_http_status(:ok)
      expect(results_text).to include("Data coming soon")
      expect(results_text).not_to match(/NaN|Infinity/)
      expect(results_text).not_to include("$0 ")
    end

    it "shows what it can when only rent is unknown" do
      City.update_all(rent_1br_monthly: nil)

      get root_path

      expect(results_text).to include("$6,052")
      expect(results_text).to include("Rent check: Data coming soon")
      expect(results_text).to include("Data coming soon") # left after rent
    end

    it "shows what it can when only the state tax rate is unknown" do
      City.update_all(state_income_tax_rate: nil)

      get root_path

      expect(results_text).to include("Salary: $97,550 a year")
      expect(results_text).to include("Take-home pay: Data coming soon")
      expect(results_text).to include("22%")
    end

    it "does not crash with an empty database" do
      [WageEstimate, Career, City, EducationLevel, Assumption].each(&:delete_all)

      get root_path

      expect(response).to have_http_status(:ok)
      expect(doc.at_css("#results-heading").text).to eq "Pick a career and a city"
      expect(results_text).to include("Data coming soon")
    end
  end
end
