source "https://rubygems.org"

gem "rails", "~> 8.1.4", ">= 8.1.4.1"

gem "propshaft"

gem "pg", "~> 1.1"

gem "puma", ">= 5.0"

gem "jsbundling-rails"

gem "turbo-rails"

gem "stimulus-rails"

gem "cssbundling-rails"

gem "jbuilder"

gem "tzinfo-data", platforms: %i[windows jruby]

gem "solid_cable"
gem "solid_cache"
gem "solid_queue"

gem "bootsnap", require: false

gem "thruster", require: false

gem "image_processing", "~> 1.2"

group :development, :test do
  gem "debug", platforms: %i[mri windows], require: "debug/prelude"

  gem "bundler-audit", require: false

  gem "brakeman", require: false
end

group :development do
  gem "web-console"
end

group :development, :test do
  gem "amazing_print"
  gem "bullet"
  gem "dotenv"
  gem "factory_bot_rails"
  gem "faker"
  gem "herb", require: false
  gem "pry"
  gem "rspec-rails", "~> 7.1"
  gem "shoulda-matchers", "~> 6.0"
  gem "standard", require: false
  gem "standard-rails", require: false
end

group :development do
  gem "annotaterb"
  gem "rails-erd"
end

group :test do
  gem "capybara"
  gem "selenium-webdriver"
  gem "simplecov", require: false
end
