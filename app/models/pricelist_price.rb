# E-shop prices worked out from the price list (Ceník on the Kontakt page),
# so Štěpán types a unit price once instead of a price for every variant:
#
# - firewood: quantity (PRM) × the ceník price per PRM of that wood, length
#   and kind (kontejner = "volně ložené", bedny = "skládané"); the € price
#   likewise from the ceník's € column,
# - lumber with dimensions: width × height × length (m³) × the ceník price
#   per m³ of the row of the same name ("Fošny", "Trámy", ...), or of its
#   grade when the ceník has a row for it ("Prkna II. třída"),
# - by-products (Štěpka, Odkory, Piliny): the ceník price of the row of the
#   same name, per variant (one unit); a row can name the hardness first
#   ("Tvrdé dřevo - Štěpka") and then prices only hard (Dub, Buk) or soft
#   wood (Smrk), a row without it prices the rest.
#
# The ceník prices follow the same VAT rule as the e-shop (Admin > DPH):
# firewood with VAT, lumber without. Variants with no matching row, or a row
# without a single price ("---", "Po domluvě", "1 000 Kč – 1 400 Kč"), and
# boards without a width (Prkna) keep the price typed in the admin.
class PricelistPrice
  Result = Struct.new(:czk, :eur, :item, :quantity, :unit, keyword_init: true)

  # Loaded once per request (or per sync), like PricelistEshopStock.
  def initialize(items = PricelistItem.all.to_a)
    @items = items
  end

  # A Result, or nil when the variant's price is typed by hand.
  def for(variant)
    product = variant.catalog_product
    case product&.template
    when "firewood" then firewood(variant, product)
    when "lumber" then lumber(variant, product)
    else byproduct(variant, product) if product&.category == "zbytky"
    end
  end

  # Sets the price of every variant that follows the ceník; returns how many changed.
  def self.sync!
    prices = new
    CatalogVariant.includes(:catalog_product).find_each.count do |variant|
      result = prices.for(variant)
      next false unless result
      next false if variant.price_czk == result.czk && variant.price_eur == result.eur

      variant.update_columns(price_czk: result.czk, price_eur: result.eur, updated_at: Time.current)
    end
  end

  # "9 800 Kč / m<sup>3</sup>" -> 9800, "97,30 €" -> 97.3; nil for "---",
  # "Po domluvě" or a range.
  def self.amount(text)
    plain = ActionController::Base.helpers.strip_tags(text.to_s).gsub(/<[^>]*>/, "")
    return nil if plain.match?(/\d\s*[–-]\s*\d|\d\s*Kč\s*[–-]/)

    match = plain.match(/\d{1,3}(?:[  ]\d{3})+(?:[.,]\d+)?|\d+(?:[.,]\d+)?/)
    return nil unless match

    value = BigDecimal(match[0].gsub(/[  ]/, "").tr(",", "."))
    value.positive? ? value : nil
  end

  # "3 000 mm", "3000mm", "3 m", "300 cm" -> millimetres.
  def self.length_mm(text)
    match = text.to_s.match(/(\d{1,3}(?:[  ]\d{3})+|\d+(?:[.,]\d+)?)\s*(mm|cm|m)\b/i)
    return nil unless match

    value = BigDecimal(match[1].gsub(/[  ]/, "").tr(",", "."))
    (value * { "mm" => 1, "cm" => 10, "m" => 1000 }.fetch(match[2].downcase)).round
  end

  private

  def firewood(variant, product)
    section = PricelistEshopStock::SECTION_GROUPS.key(variant.variant_group)
    length = PricelistEshopStock.length_cm(variant.length_label)
    return nil unless section && length && variant.amount_value.to_i.positive?

    wood = PricelistEshopStock.normalize(product.title)
    item = @items.find do |candidate|
      candidate.category == section &&
        PricelistEshopStock.length_cm(candidate.item_name) == length &&
        candidate.subcategory.to_s.split("/").any? { |name| PricelistEshopStock.normalize(name) == wood }
    end
    czk = self.class.amount(item&.price)
    return nil unless czk

    quantity = BigDecimal(variant.amount_value)
    eur = self.class.amount(item.price_de)
    Result.new(czk: (czk * quantity).round.to_i, eur: eur && (eur * quantity).round(2), item: item, quantity: quantity, unit: "PRM")
  end

  def byproduct(variant, product)
    stock = (@stock ||= PricelistEshopStock.new(@items))
    rows = @items.select do |candidate|
      candidate.category == "zbytky" &&
        PricelistEshopStock.row_grade(PricelistEshopStock.split_hardness(candidate.item_name).last, product.title) == ""
    end
    # A row for the variant's hardness wins over one for any wood.
    item = rows.find { |row| PricelistEshopStock.split_hardness(row.item_name).first && stock.byproduct_row_matches?(row, product, variant) } ||
      rows.find { |row| PricelistEshopStock.split_hardness(row.item_name).first.nil? }
    czk = self.class.amount(item&.price)
    return nil unless czk

    Result.new(czk: czk.round.to_i, eur: nil, item: item, quantity: 1, unit: nil)
  end

  def lumber(variant, product)
    length = self.class.length_mm(variant.length_label)
    return nil unless variant.width_mm.to_i.positive? && variant.height_mm.to_i.positive? && length&.positive?

    # A row for the variant's grade ("Prkna II. třída") wins over the product's row ("Prkna").
    rows = @items.select { |candidate| candidate.category == "stavebni" }
    grades = rows.to_h { |candidate| [candidate, PricelistEshopStock.row_grade(candidate.item_name, product.title)] }
    grade = PricelistEshopStock.variant_grade(variant)
    item = (grade && rows.find { |candidate| grades[candidate] == grade }) || rows.find { |candidate| grades[candidate] == "" }
    czk = self.class.amount(item&.price)
    return nil unless czk

    volume = BigDecimal(variant.width_mm) * variant.height_mm * length / 1_000_000_000
    Result.new(czk: (volume * czk).round.to_i, eur: nil, item: item, quantity: volume, unit: "m³")
  end
end
