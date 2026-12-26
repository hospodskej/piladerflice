# Checks the outside services the live shop depends on, for real (the test
# suite replaces them with fakes, so it can't notice when one of them changes
# or goes away, as openrouteservice's old address did in November 2026).
# Runs every morning from .github/workflows/health.yml with the live keys;
# a failed run sends GitHub's failure e-mail.
#
#   bin/rails health:external
namespace :health do
  desc "Check the live site and the outside services it uses (routing, exchange rate, DeepL, e-mail)"
  task external: :environment do
    require "net/http"
    require "net/smtp"

    results = []
    # A check that fails is tried again a little later, so a single slow or
    # refused answer from an outside service doesn't send an alert.
    check = lambda do |name, required: true, &block|
      outcome = nil
      2.times do |attempt|
        sleep(20) if attempt.positive?
        Rails.cache.clear
        begin
          outcome = block.call
        rescue StandardError => e
          outcome = "#{e.class}: #{e.message}"
        end
        break if outcome == true || outcome == :skipped
      end
      ok = outcome == true
      skipped = outcome == :skipped
      results << [name, ok || (skipped && !required)]
      status = ok ? "OK " : (skipped ? "SKIP" : "FAIL")
      puts "#{status}  #{name}#{" – #{outcome}" unless ok || skipped}#{" – not configured" if skipped}"
    end

    get = lambda do |url|
      uri = URI(url)
      Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", open_timeout: 10, read_timeout: 20) do |http|
        http.get(uri.request_uri, "User-Agent" => "piladerflice-health-check")
      end
    end

    Rails.cache.clear
    smtp_address = ENV["SMTP_ADDRESS"].presence || "smtp.gmail.com"
    smtp_port = (ENV["SMTP_PORT"].presence || 587).to_i

    # The shop itself
    if (host = ENV["APP_HOSTS"].to_s.split(",").first.presence)
      ["/", "/eshop", "/kontakt"].each do |path|
        check.call("web https://#{host}#{path}") do
          response = get.call("https://#{host}#{path}")
          response.is_a?(Net::HTTPSuccess) || "HTTP #{response.code}"
        end
      end
    end

    # openrouteservice: delivery prices and address suggestions
    ors = Rails.application.config.x.ors_api_key.present?
    check.call("openrouteservice: town (Znojmo)") do
      next :skipped unless ors

      DeliveryRouteService.estimate(query: "Znojmo", country: "cz").present? || "no estimate"
    end
    check.call("openrouteservice: PSČ (671 25)") do
      next :skipped unless ors

      DeliveryRouteService.estimate(query: "671 25", country: "cz").present? || "no estimate"
    end
    check.call("openrouteservice: address in Austria") do
      next :skipped unless ors

      DeliveryRouteService.one_way_km(street: "Hauptplatz 1", city: "Retz", zip: "2070", country: "at").present? || "no distance"
    end
    check.call("openrouteservice: suggestions") do
      next :skipped unless ors

      DeliveryRouteService.suggest(text: "Hodonice", country: "cz", kind: "place").any? || "no suggestions"
    end

    # Exchange rate for the Austrian site (falls back to a fixed rate silently)
    check.call("exchange rate") do
      rate = ExchangeRateService.send(:fetch_live_rate)
      rate.to_f != ExchangeRateService::FALLBACK_RATE.to_f || "live rate unavailable, the shop uses the fallback #{rate}"
    end

    # DeepL: German texts from the admin
    check.call("DeepL", required: false) do
      next :skipped unless DeeplTranslator.available?

      DeeplTranslator.translate(["Palivové dřevo"])&.first.present? || "no translation"
    end

    # E-mail: log in to the SMTP server (nothing is sent)
    check.call("e-mail login (#{smtp_address})") do
      next :skipped if ENV["SMTP_USERNAME"].blank? || ENV["SMTP_PASSWORD"].blank?

      smtp = Net::SMTP.new(smtp_address, smtp_port)
      smtp.open_timeout = 10
      smtp_port == 465 ? smtp.enable_tls : smtp.enable_starttls
      smtp.start("piladerflice.cz", ENV["SMTP_USERNAME"], ENV["SMTP_PASSWORD"], :login) { true }
    end

    failed = results.reject(&:last).map(&:first)
    abort "\n#{failed.size} check(s) failed: #{failed.join(', ')}" if failed.any?
    puts "\nAll checks passed."
  end
end
