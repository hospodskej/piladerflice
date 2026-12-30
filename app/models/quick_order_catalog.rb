# What the "Rychlá objednávka" on the home page offers: the e-shop's
# firewood and lumber variants that are in stock, with the customer's price
# in the page's currency. The page's script (quick_order_controller.js)
# builds the drop-downs from it, and the chosen variants go to the cart.
class QuickOrderCatalog
  def initialize(locale: I18n.locale)
    @de = locale.to_sym == :de
  end

  def firewood
    @firewood ||= products("firewood").filter_map do |product|
      variants = product.catalog_variants.select(&:in_stock?).select { |variant| variant.variant_group.present? }
      next if variants.empty?

      {
        title: product.title_i18n,
        hardness: (I18n.t("kontakt.hardness.#{product.hardness}") if product.hardness.present?),
        hard: product.hardness == "hard",
        groups: variants.group_by(&:variant_group).transform_values do |group|
          group.map { |variant| price_fields(variant).merge(length: variant.length_label, amount: amount(variant)) }
        end
      }
    end
  end

  def lumber
    @lumber ||= products("lumber").filter_map do |product|
      variants = product.catalog_variants.select(&:in_stock?)
      next if variants.empty?

      graded = variants.map(&:grade).compact.uniq.size > 1
      {
        title: product.title_i18n,
        variants: variants.map do |variant|
          size = ("#{variant.width_mm}×#{variant.height_mm} mm" if variant.width_mm.present? && variant.height_mm.present?)
          grade = @de ? variant.grade_de.presence || variant.grade : variant.grade
          price_fields(variant).merge(size: [size, (grade if graded)].compact.join(" – ").presence || "–", length: variant.length_label)
        end
      }
    end
  end

  def any?
    firewood.any? || lumber.any?
  end

  # For the page's script: the lists above and how to write an amount.
  def to_json(*)
    { firewood: firewood, lumber: lumber, currency: @de ? "eur" : "czk" }.to_json
  end

  private

  def products(template)
    CatalogProduct.active.where(template: template).order(:position).includes(:catalog_variants).to_a
  end

  def price_fields(variant)
    money = variant.customer_price
    { id: variant.id, price: @de ? money.eur.to_f : money.czk, exact: @de ? money.exact_eur? : true }
  end

  def amount(variant)
    value = variant.amount_value.to_f
    value.positive? ? (value % 1).zero? ? value.to_i : value : 1
  end
end
