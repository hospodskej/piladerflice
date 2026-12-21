source "https://rubygems.org"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 8.1.3"

gem "fiddle"
# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem "propshaft"
# Use sqlite3 as the database for Active Record
gem "sqlite3", ">= 2.1"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ windows jruby ]

group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"

  gem "dotenv-rails"

  # Security checks run in CI: Brakeman scans the code, bundler-audit the gems.
  gem "brakeman", require: false
  gem "bundler-audit", require: false
end

gem "importmap-rails", "~> 2.2"

gem "turbo-rails", "~> 2.0"
gem "stimulus-rails", "~> 1.3"

gem "net-smtp", require: false

gem "bcrypt", "~> 3.1.7"

# Optimize admin-uploaded PNG/JPG images on upload (precompiled binaries, no system packages)
gem "image_optim", "~> 0.32"
gem "image_optim_pack", "~> 0.13"

# Database-backed cache (sessions, rate limits, delivery estimates) that survives deploys
gem "solid_cache"

group :development do
  # Deploys the app to our server in a Docker container [https://kamal-deploy.org]
  gem "kamal", require: false
end
