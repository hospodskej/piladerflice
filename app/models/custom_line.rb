# A line of the home page's quick order in a size or an amount the e-shop has
# no variant for ("Vlastní"):
#
# - lumber cut to the customer's width, height and length (mm), each within
#   CatalogProduct#custom_range or one of the product's own sizes, in one of
#   the product's grades (the only one is taken when it has just one),
# - firewood in a container of another amount (PRM), from the smallest to the
#   largest container of that wood and length in stock.
#
# Priced from the ceník like the variants (PricelistPrice, then Admin > DPH),
# and offered only where the ceník prices it; the home page works the price
# out the same way (QuickOrderCatalog, quick_order_controller.js). The cart
# keeps it as a line of its own (Cart#add_custom), and the order its #to_h.
class CustomLine
  FIELDS = %i[product_id width_mm height_mm length_mm grade variant_group length_label amount].freeze

  attr_reader :product

  # From the quick order's fields or a line stored in an order; nil without
  # an active product.
  def self.from(fields)
    fields = fields.to_h.symbolize_keys
    product = CatalogProduct.active.includes(:catalog_variants).find_by(id: fields[:product_id])
    new(product, fields) if product
  end

  def initialize(product, fields)
    @product = product
    @fields = fields
  end

  def valid?
    return @valid if defined?(@valid)

    @valid = (lumber? ? lumber_valid? : firewood_valid?) && !price.nil?
  end

  # A variant in stock that is exactly this line (a container of 10 PRM
  # typed in as "Vlastní"), which the cart takes instead.
  def standard_variant
    product.catalog_variants.find do |variant|
      next false unless variant.in_stock?

      if lumber?
        variant.width_mm == width_mm && variant.height_mm == height_mm && variant.grade == grade &&
          PricelistPrice.length_mm(variant.length_label) == length_mm
      else
        siblings.include?(variant) && variant.amount_value == amount
      end
    end
  end

  # What the customer pays for one, in Kč and €.
  def price
    return @price if defined?(@price)

    @price = begin
      result = PricelistPrice.new.for(probe)
      vat = VatRule.for(product.category)
      Money.from(czk: vat.customer_price(result.czk), eur: vat.customer_price_eur(result.eur)) if result&.czk.to_i.positive?
    end
  end

  # The cart's key for it: the same cut twice adds up.
  def key
    parts = lumber? ? ["#{width_mm}x#{height_mm}x#{length_mm}", grade&.parameterize] : [variant_group, PricelistEshopStock.length_cm(length_label), amount]
    ["custom", product.key.parameterize, *parts.compact].join("-")
  end

  def specs
    specs = probe.to_cart_specs
    lumber? ? [{ "type" => "key", "value" => "common.custom_size" }, *specs] : specs
  end

  def to_h
    fields = lumber? ? { width_mm: width_mm, height_mm: height_mm, length_mm: length_mm, grade: grade } : { variant_group: variant_group, length_label: length_label, amount: amount }
    { product_id: product.id, **fields }.compact.stringify_keys
  end

  private

  def lumber?
    product.template == "lumber"
  end

  def firewood?
    product.template == "firewood"
  end

  def width_mm = whole(:width_mm)
  def height_mm = whole(:height_mm)
  def length_mm = whole(:length_mm)
  def amount = whole(:amount)

  def size(dimension)
    { "width" => width_mm, "height" => height_mm, "length" => length_mm }.fetch(dimension)
  end

  # The grade asked for, or the product's only one.
  def grade
    asked = @fields[:grade].to_s.strip.presence
    asked || (grades.first if grades.one?)
  end

  def grades
    @grades ||= product.catalog_variants.filter_map { |variant| variant.grade.presence }.uniq
  end

  def variant_group
    @fields[:variant_group].to_s.presence
  end

  def length_label
    @fields[:length_label].to_s.strip.presence
  end

  def whole(field)
    value = @fields[field].to_s.strip
    value.to_i if value.match?(/\A\d+\z/)
  end

  # Each size within the custom range, or one the product has anyway (a size
  # from the list with a length of the customer's own), in one of its grades.
  def lumber_valid?
    return false unless product.custom_sizes_offered?
    return false unless grades.empty? ? grade.nil? : grades.include?(grade)

    CatalogProduct::CUSTOM_DIMENSIONS.all? do |dimension|
      value = size(dimension)
      value&.positive? && (product.custom_range(dimension).cover?(value) || product.variant_sizes(dimension).include?(value))
    end
  end

  def firewood_valid?
    return false unless firewood? && variant_group.in?(%w[kontejner bedny]) && amount&.positive? && siblings.any?

    amounts = siblings.map(&:amount_value)
    amount.between?(amounts.min, amounts.max)
  end

  # The containers (or crates) in stock of the same wood, kind and length.
  def siblings
    @siblings ||= product.catalog_variants.select do |variant|
      variant.in_stock? && variant.variant_group == variant_group && variant.length_label == length_label && variant.amount_value.to_i.positive?
    end
  end

  # A variant the size of this line, not saved: priced and described like one.
  def probe
    @probe ||=
      if lumber?
        graded = product.catalog_variants.find { |variant| grade && variant.grade == grade }
        length = length_mm && "#{ActiveSupport::NumberHelper.number_to_delimited(length_mm, delimiter: " ")} mm"
        CatalogVariant.new(catalog_product: product, width_mm: width_mm, height_mm: height_mm, length_label: length, grade: grade, grade_de: graded&.grade_de)
      else
        CatalogVariant.new(catalog_product: product, variant_group: variant_group, length_label: length_label, amount_value: amount, stacked: siblings.first&.stacked || false)
      end
  end
end
