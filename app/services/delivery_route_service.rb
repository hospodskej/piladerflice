require "net/http"
require "json"

# Driving distance from the sawmill to a delivery address, via openrouteservice:
# the address is geocoded, then routed by car from Derflice. Results are cached
# per address. Any problem (no key, address not found, service down) returns
# nil, and checkout falls back to "delivery price on request".
class DeliveryRouteService
  # The old openrouteservice address was shut down in November 2026; the same API and
  # keys live on api.heigit.org (geocoding under pelias/v1, routing under
  # openrouteservice/v2).
  GEOCODE_URL = "https://api.heigit.org/pelias/v1".freeze
  ROUTING_URL = "https://api.heigit.org/openrouteservice/v2".freeze
  # openrouteservice has no Czech postcodes ("67125" finds nothing, "671 25"
  # finds house numbers 671/25 elsewhere), so a postcode on its own is looked
  # up at OpenStreetMap's Nominatim instead (only the postcode is sent). Its
  # usage policy asks for an identifying User-Agent and few requests; results
  # are cached like every estimate.
  NOMINATIM_URL = "https://nominatim.openstreetmap.org/search".freeze
  NOMINATIM_USER_AGENT = "PilaDerflice-eshop/1.0 (+https://piladerflice.cz)".freeze
  POSTCODE_FORMATS = { "cz" => /\A\d{5}\z/, "at" => /\A\d{4}\z/ }.freeze
  ORIGIN = [16.12111, 48.80958].freeze # Pila Derflice, Derflice 66 (lon, lat)
  COUNTRIES = %w[cz at].freeze
  TIMEOUT = 4
  CACHE_TTL = 30.days
  # What the e-shop estimate looks for: towns, parts of towns and postcodes,
  # so "Znojmo" doesn't find a street or a shop of that name elsewhere.
  PLACE_LAYERS = "locality,localadmin,borough,neighbourhood,postalcode".freeze

  # Fetches a JSON document; swapped out in tests.
  class_attribute :fetcher, default: lambda { |url|
    uri = URI(url)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.open_timeout = TIMEOUT
    http.read_timeout = TIMEOUT
    response = http.get(uri.request_uri, "Accept" => "application/json, application/geo+json")
    raise "openrouteservice answered #{response.code}" unless response.is_a?(Net::HTTPSuccess)

    JSON.parse(response.body)
  }

  # Fetches a Nominatim result list; swapped out in tests.
  class_attribute :postcode_fetcher, default: lambda { |url|
    uri = URI(url)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.open_timeout = TIMEOUT
    http.read_timeout = TIMEOUT
    response = http.get(uri.request_uri, "Accept" => "application/json", "User-Agent" => NOMINATIM_USER_AGENT)
    raise "Nominatim answered #{response.code}" unless response.is_a?(Net::HTTPSuccess)

    JSON.parse(response.body)
  }

  class << self
    # One-way driving distance in whole kilometres, or nil.
    def one_way_km(street:, city:, zip:, country:)
      country = country.to_s.downcase
      return nil if api_key.blank? || street.blank? || city.blank? || !COUNTRIES.include?(country)

      cache_key = ["delivery_route_km", country, zip, city, street].map { |part| part.to_s.squish.downcase }.join("|")
      cached = Rails.cache.read(cache_key)
      return cached if cached

      destination = geocode(street: street, city: city, zip: zip, country: country)
      return nil unless destination

      meters = route_meters(destination)
      return nil unless meters

      (meters / 1000.0).round.tap { |km| Rails.cache.write(cache_key, km, expires_in: CACHE_TTL) }
    rescue StandardError => e
      Rails.logger.warn("[DeliveryRouteService] no distance for #{city} (#{country}): #{e.class}: #{e.message}")
      nil
    end

    # The estimate in the e-shop, before the customer gives a full address:
    # the distance to a town or PSČ. Returns { km:, place:, zip: } (place is
    # the town as found, e.g. "Znojmo"), or nil.
    def estimate(query:, country:)
      country = country.to_s.downcase
      query = query.to_s.squish
      return nil if api_key.blank? || query.blank? || query.length > 80 || !COUNTRIES.include?(country)

      cache_key = ["delivery_estimate", country, query.downcase].join("|")
      cached = Rails.cache.read(cache_key)
      return cached if cached

      place = geocode_place(query, country)
      return nil unless place

      meters = route_meters(place[:coordinates])
      return nil unless meters

      { km: (meters / 1000.0).round, place: place[:name], zip: place[:zip] }
        .tap { |found| Rails.cache.write(cache_key, found, expires_in: CACHE_TTL) }
    rescue StandardError => e
      Rails.logger.warn("[DeliveryRouteService] no estimate for #{query} (#{country}): #{e.class}: #{e.message}")
      nil
    end

    # Suggestions while typing: towns ("place", the "Kam vozíme?" box) or
    # addresses ("address", the checkout). Nearest to the sawmill first.
    # Returns up to 8 of { label:, street:, city:, zip:, country: }, or [] on
    # any problem (no key, too short, service down), so typing still works.
    def suggest(text:, country:, kind:)
      country = country.to_s.downcase
      text = text.to_s.squish
      return [] if api_key.blank? || text.length < 3 || text.length > 80 || !COUNTRIES.include?(country)

      layers = kind.to_s == "address" ? "address,street" : PLACE_LAYERS
      Rails.cache.fetch(["delivery_suggest", kind, country, text.downcase].join("|"), expires_in: 1.day) do
        params = { :api_key => api_key, :text => text, "boundary.country" => country.upcase, :layers => layers,
                   "focus.point.lon" => ORIGIN[0], "focus.point.lat" => ORIGIN[1] }
        features = fetcher.call("#{GEOCODE_URL}/autocomplete?#{params.to_query}").fetch("features", [])
        features.first(8).filter_map { |feature| suggestion(feature["properties"] || {}, country) }.uniq { |found| found[:label] }
      end
    rescue StandardError => e
      Rails.logger.warn("[DeliveryRouteService] no suggestions for #{text} (#{country}): #{e.class}: #{e.message}")
      []
    end

    private

    def suggestion(properties, country)
      city = properties["locality"].presence || properties["localadmin"].presence || properties["name"].presence
      return unless city

      street = [properties["street"], properties["housenumber"]].compact_blank.join(" ").presence
      { label: properties["label"].presence || city, street: street, city: city, zip: properties["postalcode"], country: country }
    end

    # A town or PSČ first; when that finds nothing (Czech postcodes are not
    # always in the map data, and people type a whole address), the same text
    # as any place or address.
    def geocode_place(query, country)
      query = query.sub(/\b(\d{3})\s(\d{2})\b/, "\\1\\2") # "671 25" -> "67125"
      return postcode_place(query, country) if POSTCODE_FORMATS[country]&.match?(query)

      feature = place_search(query, country, layers: PLACE_LAYERS) || place_search(query, country)
      coordinates = feature&.dig("geometry", "coordinates")
      return nil unless coordinates.is_a?(Array) && coordinates.size == 2

      properties = feature["properties"] || {}
      { coordinates: coordinates, name: properties["locality"].presence || properties["name"].presence || query, zip: properties["postalcode"] }
    end

    # A postcode alone: the centre of its area, named "671 25 (Tasovice)".
    # Postcodes don't move, so a found one is kept for a month (fewer calls to
    # Nominatim, which limits them), and a failed call is tried once more.
    def postcode_place(postcode, country)
      key = ["delivery_postcode", country, postcode].join("|")
      cached = Rails.cache.read(key)
      return cached if cached

      params = { postalcode: postcode, countrycodes: country, format: "jsonv2", addressdetails: 1, limit: 1 }
      url = "#{NOMINATIM_URL}?#{params.to_query}"
      result = begin
        postcode_fetcher.call(url).first
      rescue StandardError
        sleep(1) unless Rails.env.test?
        postcode_fetcher.call(url).first
      end
      return nil unless result

      address = result["address"] || {}
      zip = address["postcode"].presence || postcode
      town = address.values_at("village", "town", "city", "municipality").compact_blank.first
      { coordinates: [result["lon"].to_f, result["lat"].to_f], name: [zip, ("(#{town})" if town)].compact.join(" "), zip: zip }
        .tap { |place| Rails.cache.write(key, place, expires_in: 30.days) }
    end

    def place_search(query, country, layers: nil)
      params = { :api_key => api_key, :text => query, "boundary.country" => country.upcase, :layers => layers, :size => 1,
                 "focus.point.lon" => ORIGIN[0], "focus.point.lat" => ORIGIN[1] }
      feature = fetcher.call("#{GEOCODE_URL}/search?#{params.compact.to_query}").dig("features", 0)
      feature if feature&.dig("geometry", "coordinates").is_a?(Array)
    end

    def api_key
      Rails.application.config.x.ors_api_key
    end

    # [lon, lat] of the address, or nil.
    def geocode(street:, city:, zip:, country:)
      query = { api_key: api_key, address: street, locality: city, postalcode: zip, country: country.upcase, size: 1 }
      data = fetcher.call("#{GEOCODE_URL}/search/structured?#{query.compact_blank.to_query}")
      coordinates = data.dig("features", 0, "geometry", "coordinates")
      coordinates if coordinates.is_a?(Array) && coordinates.size == 2
    end

    def route_meters(destination)
      query = { api_key: api_key, start: ORIGIN.join(","), end: destination.join(",") }
      data = fetcher.call("#{ROUTING_URL}/directions/driving-car?#{query.to_query}")
      data.dig("features", 0, "properties", "summary", "distance")
    end
  end
end
