require "net/http"
require "json"

# Translates the admin's Czech texts to German with the DeepL API. Line
# breaks and the few formatting tags the site allows (<sup>, <strong>, ...)
# survive the trip. Any problem (no key, DeepL down, quota used up) returns
# nil, so saving in the admin never fails because of a translation.
class DeeplTranslator
  TIMEOUT = 10
  NEWLINE = '<br class="nl">'.freeze

  # Posts a JSON body to DeepL and returns the parsed answer; swapped out in tests.
  class_attribute :poster, default: lambda { |url, key, body|
    uri = URI(url)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.open_timeout = TIMEOUT
    http.read_timeout = TIMEOUT
    response = http.post(uri.request_uri, body.to_json,
                         "Authorization" => "DeepL-Auth-Key #{key}", "Content-Type" => "application/json")
    raise "DeepL answered #{response.code}" unless response.is_a?(Net::HTTPSuccess)

    JSON.parse(response.body)
  }

  class << self
    def available?
      api_key.present?
    end

    # ["Czech text", ...] → ["German text", ...] (blank texts stay blank), or nil.
    def translate(texts)
      texts = Array(texts).map(&:to_s)
      return nil unless available?
      return texts if texts.all?(&:blank?)

      to_send = texts.each_with_index.reject { |text, _| text.blank? }
      body = { text: to_send.map { |text, _| text.gsub(/\r?\n/, NEWLINE) },
               source_lang: "CS", target_lang: "DE", tag_handling: "html" }
      translations = poster.call(endpoint, api_key, body).fetch("translations")
      raise "DeepL returned #{translations.size} texts for #{to_send.size}" unless translations.size == to_send.size

      texts.dup.tap do |result|
        to_send.each_with_index do |(_, index), position|
          result[index] = translations[position].fetch("text").gsub(/\s*#{Regexp.escape(NEWLINE)}\s*/, "\n")
        end
      end
    rescue StandardError => e
      Rails.logger.warn("[DeeplTranslator] no translation: #{e.class}: #{e.message}")
      nil
    end

    private

    def api_key
      Rails.application.config.x.deepl_api_key
    end

    # Keys of the free plan end in ":fx" and have their own address.
    def endpoint
      host = api_key.end_with?(":fx") ? "api-free.deepl.com" : "api.deepl.com"
      "https://#{host}/v2/translate"
    end
  end
end
