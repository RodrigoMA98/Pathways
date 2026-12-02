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
      expect(response.body).to include("Rent is a one-bedroom HUD Fair Market Rent benchmark (FY2026) and includes basic utilities.")
    end

    it "marks Simulator as the current tab" do
      get root_path

      doc = Nokogiri::HTML(response.body)
      expect(doc.css("nav a[aria-current='page']").map(&:text)).to eq ["Simulator"]
    end
  end

  describe "GET /compare" do
    it "shows the Compare cities page and marks that tab current" do
      get compare_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Same job, two cities")
      doc = Nokogiri::HTML(response.body)
      expect(doc.css("nav a[aria-current='page']").map(&:text)).to eq ["Compare cities"]
    end
  end

  describe "data notice" do
    it "always shows what is real and what is an estimate" do
      get root_path

      expect(response.body).to include("Salary, rent and taxes use real data. Education costs and food, transportation and fun are estimates.")
      expect(response.body).not_to include("Sample data")
    end

    it "shows on the compare and sources pages too" do
      [compare_path, sources_path].each do |path|
        get path

        expect(response.body).to include("Salary, rent and taxes use real data.")
      end
    end
  end
end
