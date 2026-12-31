class CatalogProduct < ApplicationRecord
  include Translatable

  TEMPLATES = %w[firewood lumber simple_variant].freeze
  CATEGORIES = %w[palivove rezivo zbytky kamenivo].freeze
  HARDNESS_VALUES = %w[hard soft].freeze

  has_many :catalog_variants, -> { order(:position, :id) }, dependent: :destroy
  has_one_attached :image
  include OptimizesUploadedImage

  translates :title, :type_label, :subtitle, :description, :drying_note, :image_alt

  normalizes :hardness, with: ->(hardness) { hardness.presence }

  # An emptied "Pořadí" field means the default order, not NULL (the column
  # doesn't allow NULL and saving failed with an error page).
  normalizes :position, with: ->(position) { position || 0 }, apply_to_nil: true

  validates :key, presence: true, uniqueness: true
  validates :template, inclusion: { in: TEMPLATES }
  validates :category, inclusion: { in: CATEGORIES }
  validates :hardness, inclusion: { in: HARDNESS_VALUES }, allow_nil: true

  # Lumber cut to the customer's size in the quick order ("Vlastní"): width,
  # height and length in mm (CustomLine).
  CUSTOM_DIMENSIONS = %w[width height length].freeze
  CUSTOM_DIMENSIONS.each do |dimension|
    validates :"custom_#{dimension}_min_mm", :"custom_#{dimension}_max_mm", numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
  end
  validate :custom_ranges_in_order

  # The sizes a custom cut may have (mm): the admin's limits, or else from the
  # smallest to the largest of the product's variants. Nil when there's none.
  def custom_range(dimension)
    values = variant_sizes(dimension)
    min = self["custom_#{dimension}_min_mm"] || values.first
    max = self["custom_#{dimension}_max_mm"] || values.last
    min..max if min && max && min <= max
  end

  # The sizes of the product's variants in that dimension (mm), smallest first.
  def variant_sizes(dimension)
    catalog_variants.filter_map do |variant|
      dimension == "length" ? PricelistPrice.length_mm(variant.length_label) : variant.public_send("#{dimension}_mm")
    end.uniq.sort
  end

  # Whether the quick order offers this lumber in the customer's own size.
  def custom_sizes_offered?
    template == "lumber" && custom_sizes? && CUSTOM_DIMENSIONS.all? { |dimension| custom_range(dimension) }
  end

  # The "from" price: the cheapest variant in stock, or the cheapest of all
  # when none is in stock (nil without variants). Firewood is compared and
  # shown per PRM (a container of 5 PRM for 6 300 Kč = 1 260 Kč / PRM), the
  # same as in the ceník, rather than as the cheapest whole package.
  UNIT_PRICE_SQL = "(v.price_czk * 1.0 / COALESCE(NULLIF(v.amount_value, 0), 1))".freeze
  STARTING_PRICE_SQL = <<~SQL.squish
    (SELECT CAST(ROUND(COALESCE(MIN(CASE WHEN v.in_stock THEN #{UNIT_PRICE_SQL} END), MIN(#{UNIT_PRICE_SQL}))) AS INTEGER)
     FROM catalog_variants v WHERE v.catalog_product_id = catalog_products.id)
  SQL

  scope :active, -> { where(active: true) }

  # At least one variant can be bought.
  def in_stock?
    catalog_variants.any?(&:in_stock?)
  end

  # Firewood and lumber prices follow the ceník row of the same name (PricelistPrice).
  after_update_commit -> { PricelistPrice.sync! }, if: -> { saved_change_to_title? || saved_change_to_template? }
  scope :ordered, -> { order(:position, :id) }
  # Product lists: the price comes with the product instead of one or two
  # queries per product card.
  scope :with_starting_price, -> { select(arel_table[Arel.star], Arel.sql("#{STARTING_PRICE_SQL} AS starting_price_czk")) }

  # The cheapest variant's admin price (with or without VAT, see VatRule).
  def starting_price_czk
    return self[:starting_price_czk] if has_attribute?(:starting_price_czk)

    self.class.where(id: id).pick(Arel.sql(STARTING_PRICE_SQL))
  end

  # The "from" price the customer sees, with VAT, in Kč and € (Money): the variant behind it - the
  # cheapest in stock, or the cheapest of all, per PRM for firewood - or nil
  # without variants.
  def customer_starting_price
    variants = catalog_variants.to_a
    cheapest = (variants.select(&:in_stock?).presence || variants).min_by(&:unit_price_czk)
    cheapest&.customer_unit_price
  end

  # Firewood "from" prices are per PRM.
  def priced_per_unit?
    template == "firewood"
  end

  def vat_rule
    VatRule.for(category)
  end

  private

  def custom_ranges_in_order
    CUSTOM_DIMENSIONS.each do |dimension|
      min, max = self["custom_#{dimension}_min_mm"], self["custom_#{dimension}_max_mm"]
      errors.add(:"custom_#{dimension}_max_mm", :greater_than_or_equal_to, count: min) if min && max && max < min
    end
  end
end
