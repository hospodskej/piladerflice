class PricelistItem < ApplicationRecord
  include Translatable
  translates :item_name, :details, :subcategory

  FIREWOOD_CATEGORIES = %w[palivove_volne palivove_skladane].freeze

  # The columns each ceník table on the kontakt page actually shows, in the
  # order the admin edits them. Kamenivo is a single price cell.
  CATEGORY_FIELDS = {
    "stavebni" => %w[item_name details price],
    "palivove_volne" => %w[subcategory item_name price],
    "palivove_skladane" => %w[subcategory item_name price],
    "zbytky" => %w[item_name price],
    "kamenivo" => %w[price],
    "sluzby" => %w[item_name price]
  }.freeze
  CATEGORIES = CATEGORY_FIELDS.keys.freeze
  SINGLE_ITEM_CATEGORIES = %w[kamenivo].freeze

  validates :category, inclusion: { in: CATEGORIES }
  validates :price, presence: true
  validates :item_name, presence: true, if: -> { CATEGORY_FIELDS.fetch(category, []).include?("item_name") }
  validates :subcategory, presence: true, if: -> { FIREWOOD_CATEGORIES.include?(category) }

  HARDNESS = %w[hard soft].freeze
  normalizes :hardness, with: ->(hardness) { hardness.presence }
  validates :hardness, inclusion: { in: HARDNESS }, allow_nil: true

  scope :ordered, -> { order(:position, :id) }

  # One wood is hard or soft in both firewood tables: setting it on one row
  # sets it on every row of the same woods.
  after_save :share_hardness, if: -> { saved_change_to_hardness? && FIREWOOD_CATEGORIES.include?(category) }

  # The e-shop's firewood and lumber prices are worked out from these rows.
  after_commit { PricelistPrice.sync! }

  # The delivery row shows what the shop charges per km (Admin > Doprava).
  def price_i18n
    if delivery_rate?
      return "#{ExchangeRateService.display_amount(Setting.delivery_per_km)} / km"
    end

    cs_price = read_attribute(:price)
    return cs_price unless I18n.locale == :de

    if FIREWOOD_CATEGORIES.include?(category)
      read_attribute(:price_de).presence || cs_price
    else
      template = read_attribute(:price_de).presence || cs_price
      ExchangeRateService.convert_price_string(template)
    end
  end

  # Shown in the price list: the e-shop's stock for rows that match e-shop
  # variants (PricelistEshopStock) and are set to follow it, otherwise the
  # availability chosen in Admin > Ceník.
  def available_now?
    availability_from_eshop? ? eshop_availability : available?
  end

  def availability_from_eshop?
    follow_eshop? && !eshop_availability.nil?
  end

  # true/false from the e-shop, nil when no e-shop variant matches the row.
  def eshop_availability
    PricelistEshopStock.current.available?(self)
  end

  # The admin's one select: "eshop" (follow the e-shop), "1" or "0".
  def availability
    follow_eshop? ? "eshop" : (available? ? "1" : "0")
  end

  def availability=(value)
    case value.to_s
    when "eshop" then self.follow_eshop = true
    when "1", "true" then assign_attributes(follow_eshop: false, available: true)
    when "0", "false" then assign_attributes(follow_eshop: false, available: false)
    end
  end

  private

  def share_hardness
    self.class.where(category: FIREWOOD_CATEGORIES, subcategory: subcategory).where.not(id: id).update_all(hardness: hardness)
  end
end
