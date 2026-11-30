require "rails_helper"

RSpec.describe "Pages", type: :request do
  describe "GET /" do
    it "shows the simulator with the header and footer" do
      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Pathways")
      expect(response.body).to include("A salary is not a paycheck.")
      expect(response.body).to include("Simulator")
      expect(response.body).to include("What this app does not show")
      expect(response.body).to include("The median is not starting pay.")
    end

    it "marks Simulator as the current tab" do
      get root_path

      doc = Nokogiri::HTML(response.body)
      expect(doc.css("nav a[aria-current='page']").map(&:text)).to eq ["Simulator"]
    end
  end

  describe "GET /compare" do
    it "shows the compare placeholder and marks that tab current" do
      get compare_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Side-by-side city comparison is coming later.")
      doc = Nokogiri::HTML(response.body)
      expect(doc.css("nav a[aria-current='page']").map(&:text)).to eq ["Compare cities"]
    end
  end

  describe "sample data banner" do
    it "shows when a dummy row exists" do
      create(:career, source: "DUMMY")

      get root_path

      expect(response.body).to include("Sample data. Not real numbers yet.")
    end

    it "is hidden when no dummy rows exist" do
      create(:career, source: "BLS OEWS May 2025")

      get root_path

      expect(response.body).not_to include("Sample data. Not real numbers yet.")
    end
  end
end
