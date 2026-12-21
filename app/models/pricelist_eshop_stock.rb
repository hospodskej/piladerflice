# Whether a row of the price list (Ceník on the Kontakt page) is available,
# taken from the e-shop's "Skladem" ticks instead of a checkbox of its own, so
# Štěpán marks stock in one place (Katalog a ceny).
#
# Firewood rows match e-shop variants by
# - wood: the row's woods ("Jasan / Dub") against the products' names,
# - kind: "volně ložené" = kontejner, "skládané" (bedny) = bedny,
# - length: "1m" = "100 cm", "50cm" = "50 cm", ...
# Lumber and by-product rows match the product of the same name ("Prkna
# (24mm)" = Prkna), any of its variants. A by-product row can name the
# hardness first ("Tvrdé dřevo - Štěpka"): it then follows only the variants
# of hard (Dub, Buk) or soft wood (Smrk) of that product. The stone row matches the stone
# products. A row is available when any matching variant is in stock. A row
# with no match (e.g. "Ostatní tvrdé" isn't sold in the e-shop) keeps its own
# checkbox in Admin > Ceník. A product switched off in the e-shop (not
# "Aktivní") still matches, as unavailable.
class PricelistEshopStock
  SECTION_GROUPS = { "palivove_volne" => "kontejner", "palivove_skladane" => "bedny" }.freeze
  # Price-list section => e-shop category, for rows matched by product name.
  SECTION_CATEGORIES = { "stavebni" => "rezivo", "zbytky" => "zbytky", "kamenivo" => "kamenivo" }.freeze

  # Loaded once per request.
  def self.current
    Current.pricelist_eshop_stock ||= new
  end

  # Woods that are soft when the firewood ceník doesn't say (Admin > Ceník, Dřevo).
  SOFTWOODS = %w[smrk borovice modrin jedle].freeze
  # "Tvrdé dřevo - ", "Měkké dřevo: ", "Tvrdé - " at the start of a row name.
  HARDNESS_PREFIX = /\A(tvrde|mekke)(?:\s+drevo)?\s*[-–:]\s*/

  def initialize(items = nil)
    @products = CatalogProduct.includes(:catalog_variants).to_a
    @inactive_ids = @products.reject(&:active?).to_set(&:id)
    @items = items
  end

  # "Tvrdé dřevo - Štěpka" -> ["hard", "Štěpka"]; "Piliny" -> [nil, "Piliny"].
  def self.split_hardness(row_name)
    name = row_name.to_s.squish
    match = I18n.transliterate(name.downcase).match(HARDNESS_PREFIX)
    return [nil, name] unless match

    [match[1] == "tvrde" ? "hard" : "soft", name[match[0].length..].to_s.strip]
  end

  # "hard" or "soft" for a wood name ("Dub"): the hardness set on its firewood
  # ceník rows, else soft for conifers and hard for the rest.
  def wood_hardness(wood)
    name = self.class.normalize(wood)
    @wood_hardness ||= (@items || PricelistItem.where(category: PricelistItem::FIREWOOD_CATEGORIES).to_a)
      .select { |item| PricelistItem::FIREWOOD_CATEGORIES.include?(item.category) && item.hardness.present? }
      .each_with_object({}) { |item, map| item.subcategory.to_s.split("/").each { |part| map[normalize_name(part)] ||= item.hardness } }
    @wood_hardness[name] || (SOFTWOODS.include?(name) ? "soft" : "hard")
  end

  # Whether a by-product row ("Tvrdé dřevo - Štěpka") stands for a variant
  # (Štěpka, Dub).
  def byproduct_row_matches?(item, product, variant)
    hardness, name = self.class.split_hardness(item.item_name)
    return false unless self.class.row_grade(name, product.title) == ""

    hardness.nil? || hardness == wood_hardness(variant.variant_label.presence || variant.key)
  end

  # true/false from the e-shop, or nil when the e-shop has no matching variant.
  def available?(item)
    variants = variants_for(item)
    variants.any? ? variants.any? { |variant| variant.in_stock? && @inactive_ids.exclude?(variant.catalog_product_id) } : nil
  end

  # The e-shop products a row follows ("Jasan, Dub"), for the admin.
  def product_titles(item)
    products_for(item).select { |product| variants_for(item, [ product ]).any? }
                      .map { |product| product.active? ? product.title : "#{product.title} (neaktivní)" }
  end

  private

  def variants_for(item, products = products_for(item))
    group = SECTION_GROUPS[item.category]
    unless group
      # "Prkna II. třída" follows only the boards of that grade, "Tvrdé dřevo - Štěpka" only hard wood.
      return products.flat_map do |product|
        product.catalog_variants.select do |variant|
          if item.category == "zbytky"
            byproduct_row_matches?(item, product, variant)
          else
            self.class.grade_matches?(item.item_name, product.title, variant)
          end
        end
      end
    end

    variants = products.flat_map(&:catalog_variants)

    length = self.class.length_cm(item.item_name)
    return [] unless length

    variants.select { |variant| variant.variant_group == group && self.class.length_cm(variant.length_label) == length }
  end

  def products_for(item)
    if SECTION_GROUPS.key?(item.category)
      names = item.subcategory.to_s.split("/").map { |name| self.class.normalize(name) }
      firewood = @products.select { |product| product.category == "palivove" }
      firewood.select { |product| names.include?(self.class.normalize(product.title)) }
    elsif (category = SECTION_CATEGORIES[item.category])
      products = @products.select { |product| product.category == category }
      # The single stone row stands for all the stone; other rows for the product of their name.
      return products if item.category == "kamenivo"

      name = item.category == "zbytky" ? self.class.split_hardness(item.item_name).last : item.item_name
      products.reject { |product| self.class.row_grade(name, product.title).nil? }
    else
      []
    end
  end

  # How a ceník row's name relates to a product: "" when it is the product's
  # name ("Prkna (24mm)" for Prkna), the grade when it names one ("Prkna II.
  # třída" -> "ii"), nil when it is about something else.
  def self.row_grade(row_name, product_title)
    name = normalize(row_name)
    title = normalize(product_title)
    return "" if name == title
    return nil unless name.start_with?("#{title} ")

    name.delete_prefix(title).strip[/\A(i{1,3}|iv|v)\b/, 1]
  end

  # "II. jakostní třída" -> "ii"; nil without a grade.
  def self.variant_grade(variant)
    variant.grade.to_s.strip[/\A(I{1,3}|IV|V)\b/i, 1]&.downcase
  end

  def self.grade_matches?(row_name, product_title, variant)
    grade = row_grade(row_name, product_title)
    grade.nil? ? false : (grade.empty? || grade == variant_grade(variant))
  end

  # "Prkna (24mm)" -> "prkna": lowercase, no accents, no note in brackets.
  def self.normalize(name)
    I18n.transliterate(name.to_s.sub(/\(.*?\)/, "").squish.downcase)
  end

  def normalize_name(name) = self.class.normalize(name)

  # "1m", "1 m", "100 cm", "33cm" -> centimetres; nil when there's no length.
  def self.length_cm(text)
    match = text.to_s.match(/(\d+(?:[.,]\d+)?)\s*(cm|m)\b/i)
    return nil unless match

    value = match[1].tr(",", ".").to_f
    (match[2].downcase == "m" ? value * 100 : value).round
  end
end
