require "rails_helper"

RSpec.describe "Simulator", type: :request do
  before { load Rails.root.join("db/seeds.rb") }

  let(:doc) { Nokogiri::HTML(response.body) }

  it "shows the default choices and numbers" do
    get root_path

    expect(response).to have_http_status(:ok)
    expect(doc.at_css("#results-heading").text).to eq "Registered Nurse in Chicago, IL"
    expect(response.body).to include("$97,550")
    expect(doc.at_css("#career option[selected]").text).to eq "Registered Nurse"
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
    denver = City.find_by!(name: "Denver, CO")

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

    it "shows the rent label as text with an icon" do
      get root_path

      badge = doc.at_css("turbo-frame#results [aria-label='Rent check'] div.rounded-full")
      expect(badge.text.squish).to eq "\u2713 Affordable"
      expect(badge.at_css("[aria-hidden='true']")).to be_present
    end

    it "labels a high rent as Severely burdened" do
      City.find_by!(name: "Chicago, IL").update!(rent_1br_monthly: 5_000)

      get root_path

      expect(results_text).to include("Severely burdened")
    end

    it "shows Data coming soon for unknown values" do
      WageEstimate.update_all(annual_median: nil)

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
