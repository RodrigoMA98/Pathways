require "rails_helper"

# Screens on the real seeded data (no pinned numbers).
RSpec.describe "Real data screens", type: :request do
  before { load Rails.root.join("db/seeds.rb") }

  let(:doc) { Nokogiri::HTML(response.body) }
  let(:results_text) { doc.at_css("turbo-frame#results").text.squish }
  let(:nurse) { Career.find_by!(slug: "registered-nurse") }
  let(:chicago) { City.find_by!(slug: "chicago") }
  let(:austin) { City.find_by!(slug: "austin") }

  describe "dropdowns" do
    it "groups the 20 careers by category and keeps 7 cities" do
      get root_path

      groups = doc.css("#career optgroup")
      expect(groups.pluck("label")).to eq Career.distinct.order(:category).pluck(:category)
      expect(doc.css("#career option").size).to eq 20
      expect(doc.css("#city option").size).to eq 7
      expect(doc.at_css("#career option[selected]").text).to eq "Registered nurse"
      expect(doc.at_css("#city option[selected]").text).to eq "Chicago, IL"
    end

    it "groups the careers on the compare page too" do
      get compare_path

      expect(doc.css("#compare_career optgroup")).not_to be_empty
      expect(doc.css("#compare_career option").size).to eq 20
    end
  end

  describe "pay label, range and note" do
    it "shows local pay and the lower-end to upper-end range" do
      get root_path

      expect(doc.at_css("#pay-label").text).to eq "Local pay, Chicago-Naperville-Elgin, IL-IN"
      expect(doc.at_css("#pay-range").text).to eq "Lower-end to upper-end pay: $77,410 to $119,260"
      expect(results_text).not_to match(/starting/i)
      expect(doc.at_css("#small-sample-note")).to be_nil
    end

    it "says National data and uses national low and high pay when local pay is missing" do
      WageEstimate.find_by!(career: nurse, city: chicago).update!(annual_median: nil)

      get root_path

      expect(doc.at_css("#pay-label").text).to eq "National data"
      expect(results_text).to include("Salary: $97,550 a year")
      expect(doc.at_css("#pay-range").text).to eq "Lower-end to upper-end pay: $68,940 to $137,470"
    end

    it "shows the small-sample note for lower reliability rows" do
      row = WageEstimate.find_by!(data_reliability: "lower")

      get root_path, params: {career_id: row.career_id, city_id: row.city_id}

      expect(doc.at_css("#small-sample-note").text).to eq "Some local estimates are based on small samples."
    end

    it "shows Data coming soon when the range is unknown" do
      WageEstimate.find_by!(career: nurse, city: chicago).update!(wage_p10: nil)

      get root_path

      expect(doc.at_css("#pay-range").text).to eq "Lower-end to upper-end pay: Data coming soon"
    end

    it "shows no label and no range when there is no pay at all" do
      WageEstimate.find_by!(career: nurse, city: chicago).update!(annual_median: nil)
      nurse.update!(median: nil)

      get root_path

      expect(doc.at_css("#pay-label")).to be_nil
      expect(doc.at_css("#pay-range").text).to eq "Lower-end to upper-end pay: $68,940 to $137,470"
      expect(results_text).to include("Data coming soon")
    end
  end

  describe "compare page National data tag" do
    def salary_cells
      doc.css("turbo-frame#comparison tbody tr").first.css("td").map { |cell| cell.text.squish }
    end

    it "shows no tag when both cities use local pay" do
      get compare_path

      expect(salary_cells.join(" ")).not_to include("National data")
    end

    it "tags only the city that falls back to the national median" do
      WageEstimate.find_by!(career: nurse, city: austin).update!(annual_median: nil)

      get compare_path

      expect(salary_cells[0]).to eq "$100,490"
      expect(salary_cells[1]).to eq "$97,550 National data"
    end
  end

  describe "footer and sources page" do
    it "adds the footer lines and the Data and sources link" do
      get root_path

      footer = doc.at_css("footer").text.squish
      expect(footer).to include("Local figures are for the metro area, not the city alone.")
      expect(footer).to include("Annual pay assumes full-time work all year.")
      expect(doc.at_css("footer a[href='#{sources_path}']").text).to eq "Data and sources"
    end

    it "lists each source with a link and an as-of date" do
      get sources_path
      text = doc.text.squish
      links = doc.css("main a").pluck("href")

      expect(response).to have_http_status(:ok)
      expect(text).to include("BLS OEWS (May 2025)", "May 2025 (released May 15, 2026)")
      expect(text).to include("HUD Fair Market Rent (FY2026)", "FY2026")
      expect(text).to include("Tax Foundation state rates (2026)", "As of: 2026")
      expect(text).to include("IRS 2026 brackets", "Rev. Proc. 2025-32")
      expect(links).to include(
        "https://www.irs.gov/pub/irs-drop/rp-25-32.pdf",
        "https://studentaid.gov/understand-aid/types/loans/subsidized-unsubsidized",
        "https://www.bls.gov/oes/special-requests/oesm25nat.zip"
      )
    end

    it "reads the loan rate and tax constants instead of typed text" do
      Assumption.find_by!(key: "loan_rate").update!(value: 0.05)

      get sources_path
      text = doc.text.squish

      expect(text).to include("Rate used in this app: 5.00%")
      expect(text).to include("Standard deduction used: $16,100")
      expect(text).to include("up to $184,500")
    end
  end
end
