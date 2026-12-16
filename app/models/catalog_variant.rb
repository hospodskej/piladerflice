class CatalogVariant < ApplicationRecord
  include Translatable

  belongs_to :catalog_product
  has_one_attached :image
  include OptimizesUploadedImage

  translates :variant_label
  translates :grade

  # An emptied "Pořadí" field means the default order, not NULL (the column
  # doesn't allow NULL and saving failed with an error page).
  normalizes :position, with: ->(position) { position || 0 }, apply_to_nil: true

  validates :key, presence: true, uniqueness: { scope: :catalog_product_id }
  validates :price_czk, numericality: { greater_than: 0 }
  validates :price_eur, numericality: { greater_than: 0 }, allow_nil: true
  validates :variant_group, inclusion: { in: %w[kontejner bedny] }, allow_nil: true

  scope :ordered, -> { order(:position, :id) }

  before_validation :apply_pricelist_price

  # How the price follows the ceník (PricelistPrice::Result), or nil when it's typed by hand.
  def pricelist_price
    return @pricelist_price if defined?(@pricelist_price)

    @pricelist_price = PricelistPrice.new.for(self)
  end

  # Firewood: neatly stacked ("rovnané/skládané") rather than loose
  # ("sypané"). Crates are always stacked; in a container it depends on the
  # wood (50 cm and 1 m are stacked, 25 and 33 cm are poured in loose).
  # The picture of a variant without its own photo, as the e-shop shows it:
  # the shared container or crate photo (an asset path, replaceable in
  # Obrázky na webu), or for lumber the product's photo.
  # "Odebrat vlastní fotku" in the admin (Admin::CatalogVariantsController).
  attr_accessor :remove_image

  def default_image
    case catalog_product.template
    when "lumber" then catalog_product.image
    else variant_group == "bedny" ? "eshop/bedna.webp" : "eshop/container.webp"
    end
  end

  def stacked?
    variant_group == "bedny" || super
  end

  # What the customer pays (with VAT): price_czk is what the admin typed,
  # with or without VAT depending on the category (VatRule).
  def customer_price_czk
    VatRule.for(catalog_product.category).customer_price(price_czk)
  end

  # The customer's price in Kč and € (the € price typed in the admin, with
  # the same VAT rule as the Kč one; without one, converted at today's rate).
  def customer_price
    Money.from(czk: customer_price_czk, eur: VatRule.for(catalog_product.category).customer_price_eur(price_eur))
  end

  # How many units (PRM) the price is for: a firewood container of 5 PRM is 5,
  # anything else 1.
  def units
    amount_value.to_i.positive? ? amount_value : 1
  end

  def unit_price_czk
    BigDecimal(price_czk.to_s) / units
  end

  # The customer's price per unit (Kč and €, with VAT).
  def customer_unit_price
    customer_price / units
  end

  def grade_filter_key
    grade.presence && grade.parameterize
  end

  def apply_pricelist_price
    remove_instance_variable(:@pricelist_price) if defined?(@pricelist_price)
    result = pricelist_price
    return unless result

    self.price_czk = result.czk
    self.price_eur = result.eur
  end

  def to_cart_specs
    specs = []

    case catalog_product.template
    when "firewood"
      variant_key = stacked? ? "common.stacked_variant" : "common.loose_variant"
      specs << { "type" => "key", "value" => variant_key }
      specs << { "type" => "raw", "value" => length_label } if length_label.present?
      specs << { "type" => "amount", "value" => amount_value, "unit_key" => "common.per_m3" } if amount_value.present?
    when "lumber"
      specs << { "type" => "bilingual", "value" => grade, "value_de" => grade_de } if grade.present?
      specs << { "type" => "raw", "value" => length_label } if length_label.present?
      specs << { "type" => "raw", "value" => "#{width_mm}×#{height_mm} mm" } if width_mm.present? && height_mm.present?
    when "simple_variant"
      specs << { "type" => "bilingual", "value" => variant_label, "value_de" => variant_label_de }
    end

    specs
  end
end
