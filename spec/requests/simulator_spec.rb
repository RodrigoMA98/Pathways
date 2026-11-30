require "rails_helper"

RSpec.describe "Simulator", type: :request do
  before { load Rails.root.join("db/seeds.rb") }

  let(:doc) { Nokogiri::HTML(response.body) }

  it "shows the default choices and numbers" do
    get root_path

    expect(response).to have_http_status(:ok)
    expect(doc.at_css("#results-heading").text).to eq "Registered Nurse in Chicago, IL"
    expect(response.body).to include("$97,550", "$1,581", "$40,000")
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

  it "shows Data coming soon for unknown values" do
    WageEstimate.update_all(annual_median: nil)
    City.update_all(rent_1br_monthly: nil)

    get root_path

    expect(doc.css("#results-heading ~ dl dd").map(&:text)).to eq ["Data coming soon", "Data coming soon", "$40,000"]
  end

  it "does not crash with an empty database" do
    [WageEstimate, Career, City, EducationLevel, Assumption].each(&:delete_all)

    get root_path

    expect(response).to have_http_status(:ok)
    expect(doc.at_css("#results-heading").text).to eq "Pick a career and a city"
    expect(doc.css("#results-heading ~ dl dd").map(&:text)).to eq ["Data coming soon", "Data coming soon", "$0"]
  end
end
