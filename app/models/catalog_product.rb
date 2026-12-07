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

  # The "from" price: the cheapest variant in stock, or the cheapest of all
  # when none is in stock (nil without variants).
  STARTING_PRICE_SQL = <<~SQL.squish
    (SELECT COALESCE(MIN(CASE WHEN v.in_stock THEN v.price_czk END), MIN(v.price_czk))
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

  # The "from" price the customer sees, with VAT.
  def customer_starting_price_czk
    vat_rule.customer_price(starting_price_czk)
  end

  # The same in Kč and € (Money): the variant behind the "from" price - the
  # cheapest in stock, or the cheapest of all - or nil without variants.
  def customer_starting_price
    variants = catalog_variants.to_a
    cheapest = (variants.select(&:in_stock?).presence || variants).min_by(&:price_czk)
    cheapest&.customer_price
  end

  def vat_rule
    VatRule.for(category)
  end
end
