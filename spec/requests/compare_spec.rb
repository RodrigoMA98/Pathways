require "rails_helper"

RSpec.describe "Compare cities", type: :request do
  before { load_seeds_with_pinned_numbers }

  let(:doc) { Nokogiri::HTML(response.body) }
  let(:rows) do
    doc.css("turbo-frame#comparison tbody tr").map { |row| row.css("th, td").map { |cell| cell.text.squish } }
  end

  def city(slug) = City.find_by!(slug: slug)

  it "shows the nurse in Chicago vs Austin by default" do
    get compare_path

    expect(response).to have_http_status(:ok)
    expect(doc.at_css("#compare_career option[selected]").text).to eq "Registered nurse"
    expect(doc.at_css("#compare_city_a option[selected]").text).to eq "Chicago, IL"
    expect(doc.at_css("#compare_city_b option[selected]").text).to eq "Austin, TX"
  end

  it "has a row for each comparison with values and a difference" do
    get compare_path

    expect(doc.css("turbo-frame#comparison thead th").map { |th| th.text.squish }).to eq [
      "What we compare", "Chicago, IL", "Austin, TX", "Difference (Austin, TX vs Chicago, IL)"
    ]
    labels = ["Salary", "Total taxes", "Take-home pay", "Rent", "Left after rent", "Rent share of salary", "Time to build safety net"]
    expect(doc.css("turbo-frame#comparison tbody th").map { |th| th.children.first.text.squish }).to eq labels
    expect(rows[0][1..]).to eq ["$97,550", "$89,000", "$8,550 less 8.8% less"]
    expect(rows[1][1..]).to eq ["$24,922", "$17,559", "$7,364 less 29.5% less"]
    expect(rows[2][1..]).to eq ["$6,052", "$5,953", "$99 less 1.6% less"]
    expect(rows[3][1..]).to eq ["$18,972", "$19,800", "$828 more 4.4% more"]
    expect(rows[4][1..]).to eq ["$53,656", "$51,642", "$2,014 less 3.8% less"]
    expect(rows[5][1..]).to eq ["19.4% Affordable", "22.2% Affordable", "2.8 points more"]
    expect(rows[6][1..]).to eq ["11.0 months", "11.4 months", "0.4 months more"]
  end

  it "uses real table headers and a caption" do
    get compare_path

    expect(doc.css("turbo-frame#comparison tbody th[scope='row']").size).to eq 7
    expect(doc.css("turbo-frame#comparison thead th[scope='col']").size).to eq 4
    expect(doc.at_css("turbo-frame#comparison caption").text).to include("yearly total")
  end

  it "tags only the biggest gap row, with text" do
    get compare_path

    tags = doc.css("turbo-frame#comparison tbody tr").select { |row| row.text.include?("Biggest gap") }
    expect(tags.size).to eq 1
    expect(tags.first.at_css("th").text.squish).to start_with("Total taxes")
  end

  it "has a takeaway with the state income tax note" do
    get compare_path

    takeaway = doc.at_css("turbo-frame#comparison [aria-live='polite']").text.squish
    expect(takeaway).to eq "Biggest gap: total taxes. In Austin, TX it is $7,364 less than in Chicago, IL. " \
      "IL charges about 4.95% state income tax. TX has no state income tax."
  end

  it "marks the Compare tab as the current page" do
    get compare_path

    expect(doc.css("nav a[aria-current='page']").map(&:text)).to eq ["Compare cities"]
  end

  it "labels the dropdowns and has no submit button" do
    get compare_path

    %w[compare_career compare_city_a compare_city_b].each do |id|
      expect(doc.at_css("label[for='#{id}']")).to be_present
    end
    expect(doc.css("form input[type=submit], form button")).to be_empty
  end

  it "submits as soon as a dropdown changes, into a Turbo Frame" do
    get compare_path

    form = doc.at_css("form[data-controller='choices']")
    expect(form["data-action"]).to eq "change->choices#submit"
    expect(form["data-turbo-frame"]).to eq "comparison"
    expect(form["data-turbo-action"]).to eq "advance"
  end

  it "uses the URL params and carries the simulator choices along" do
    electrician = Career.find_by!(name: "Electrician")

    get compare_path, params: {career_id: electrician.id, city_a_id: city("denver").id, city_b_id: city("atlanta").id,
                               borrow: 15_000, savings: 25, months: 6}

    expect(doc.at_css("#compare_career option[selected]").text).to eq "Electrician"
    expect(doc.at_css("#compare_city_a option[selected]").text).to eq "Denver, CO"
    expect(doc.at_css("#compare_city_b option[selected]").text).to eq "Atlanta, GA"
    expect(doc.at_css("input[name='borrow']")["value"]).to eq "15000"
    expect(doc.at_css("input[name='savings']")["value"]).to eq "25"
    expect(doc.at_css("input[name='months']")["value"]).to eq "6"
    expect(rows[0][1..3]).to eq ["$66,000", "$60,000", "$6,000 less 9.1% less"]
    expect(rows.last.first).to include("6 months of expenses")
  end

  it "has a Back to simulator button that keeps the choices" do
    electrician = Career.find_by!(name: "Electrician")
    denver = city("denver")

    get compare_path, params: {career_id: electrician.id, city_a_id: denver.id, borrow: 15_000, savings: 25, months: 6}

    link = doc.at_css("turbo-frame#comparison a")
    expect(link.text).to eq "Back to simulator"
    expect(link["data-turbo-frame"]).to eq "_top"
    query = Rack::Utils.parse_query(URI(link["href"]).query)
    expect(URI(link["href"]).path).to eq "/"
    expect(query).to include("career_id" => electrician.id.to_s, "city_id" => denver.id.to_s,
      "borrow" => "15000", "savings" => "25", "months" => "6")
  end

  it "uses Chicago as City B when City A is Austin" do
    get compare_path, params: {city_a_id: city("austin").id}

    expect(doc.at_css("#compare_city_b option[selected]").text).to eq "Chicago, IL"
  end

  it "says the cities look the same when A and B are the same city" do
    get compare_path, params: {city_a_id: city("denver").id, city_b_id: city("denver").id}

    expect(doc.at_css("turbo-frame#comparison [aria-live='polite']").text.squish)
      .to eq "These two cities look the same for this job."
    expect(response.body).not_to include("Biggest gap")
    expect(rows[0][3]).to eq "Same"
  end

  it "shows Data coming soon for unknown values" do
    nurse = Career.find_by!(name: "Registered nurse")
    WageEstimate.find_by!(career: nurse, city: city("austin")).update!(annual_median: nil)
    nurse.update!(median: nil) # no national pay to fall back on either

    get compare_path

    expect(rows[0][1..]).to eq ["$97,550", "Data coming soon", "Data coming soon"]
    expect(rows[1][2]).to eq "Data coming soon"
    expect(rows[3][1..3]).to eq ["$18,972", "$19,800", "$828 more 4.4% more"]
    expect(response.body).not_to match(/NaN|Infinity/)
  end

  it "shows No savings for the time to build when savings is 0" do
    get compare_path, params: {savings: 0}

    expect(rows.last[1..]).to eq ["No savings", "No savings", "n/a"]
  end

  it "does not crash with an empty database" do
    [WageEstimate, Career, City, EducationLevel, Assumption].each(&:delete_all)

    get compare_path

    expect(response).to have_http_status(:ok)
    expect(doc.at_css("turbo-frame#comparison [aria-live='polite']").text.squish).to eq "Data coming soon"
  end
end
