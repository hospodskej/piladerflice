# What the "Rychlá objednávka" on the home page offers: the e-shop's
# firewood and lumber variants that are in stock, with the customer's price
# in the page's currency, and what the customer may ask for in a size of
# their own ("Vlastní", see CustomLine): lumber's size ranges and price per
# m³, firewood containers between the smallest and the largest, at the
# ceník's price per PRM. The page's
# script (quick_order_controller.js) builds the drop-downs from it, and the
# chosen variants and custom lines go to the cart.
class QuickOrderCatalog
  def initialize(locale: I18n.locale)
    @de = locale.to_sym == :de
  end

  def firewood
    @firewood ||= products("firewood").filter_map do |product|
      variants = product.catalog_variants.select(&:in_stock?).select { |variant| variant.variant_group.present? }
      next if variants.empty?

      {
        id: product.id,
        title: product.title_i18n,
        hardness: (I18n.t("kontakt.hardness.#{product.hardness}") if product.hardness.present?),
        hard: product.hardness == "hard",
        groups: variants.group_by(&:variant_group).transform_values do |group|
          group.map { |variant| price_fields(variant).merge(length: variant.length_label, amount: amount(variant)) }
        end,
        custom: custom_amounts(product, variants)
      }
    end
  end

  def lumber
    @lumber ||= products("lumber").filter_map do |product|
      variants = product.catalog_variants.select(&:in_stock?)
      next if variants.empty?

      graded = variants.map(&:grade).compact.uniq.size > 1
      {
        id: product.id,
        title: product.title_i18n,
        variants: variants.map do |variant|
          size = ("#{variant.width_mm}×#{variant.height_mm} mm" if variant.width_mm.present? && variant.height_mm.present?)
          price_fields(variant).merge(size: [size, (grade_label(variant.grade, product) if graded)].compact.join(" – ").presence || "–", length: variant.length_label,
                                      width: variant.width_mm, height: variant.height_mm, length_mm: PricelistPrice.length_mm(variant.length_label), grade: variant.grade)
        end,
        custom: custom_sizes(product)
      }
    end
  end

  def any?
    firewood.any? || lumber.any?
  end

  # For the page's script: the lists above, how to write an amount, and
  # today's rate for the € price of a custom cut.
  def to_json(*)
    { firewood: firewood, lumber: lumber, currency: @de ? "eur" : "czk", czk_per_eur: (ExchangeRateService.czk_per_eur.to_f if @de) }.to_json
  end

  private

  # Lumber in the customer's own size: the ranges (mm), the grades to choose
  # from ("Vlastní – II. jakostní třída"), and the ceník price per m³ before
  # Admin > DPH with the VAT rate to add, so the page works the price out the
  # way CustomLine does. Nil when it isn't offered or has no ceník price.
  def custom_sizes(product)
    return unless product.custom_sizes_offered?

    # The same grades CustomLine takes: one of several, or none to ask for.
    grades = product.catalog_variants.filter_map { |variant| variant.grade.presence }.uniq
    grades = [nil] unless grades.many?
    per_m3 = grades.to_h do |grade|
      probe = CatalogVariant.new(catalog_product: product, width_mm: 1000, height_mm: 1000, length_label: "1000 mm", grade: grade)
      [grade.to_s, pricelist_unit_price(probe)&.first]
    end
    return if per_m3.values.any?(&:nil?)

    {
      width: product.custom_range("width").minmax, height: product.custom_range("height").minmax, length: product.custom_range("length").minmax,
      grades: grades.map { |grade| grade && { grade: grade, label: grade_label(grade, product) } },
      per_m3: per_m3, vat_rate: vat_rate(product)
    }
  end

  # Firewood in a container of the customer's own amount: per kind and
  # length with containers of several amounts in stock, the smallest and the
  # largest, and the ceník price per PRM (Kč, and € where the ceník has it).
  def custom_amounts(product, variants)
    groups = variants.group_by(&:variant_group).filter_map do |group, in_group|
      lengths = in_group.group_by(&:length_label).filter_map do |length, same|
        amounts = same.map(&:amount_value).compact.select(&:positive?).uniq
        next unless amounts.many?

        czk, eur = pricelist_unit_price(CatalogVariant.new(catalog_product: product, variant_group: group, length_label: length, amount_value: 1))
        [length, { min: amounts.min, max: amounts.max, czk: czk, eur: eur }] if czk
      end
      [group, lengths.to_h] if lengths.any?
    end
    { groups: groups.to_h, vat_rate: vat_rate(product) } if groups.any?
  end

  # The ceník's own price of the row pricing the variant: [Kč, € or nil].
  def pricelist_unit_price(probe)
    item = pricelist.for(probe)&.item
    czk = PricelistPrice.amount(item&.price)
    [czk.to_f, PricelistPrice.amount(item.price_de)&.to_f] if czk
  end

  # The VAT the customer's price adds (Admin > DPH); 0 when it's included.
  def vat_rate(product)
    vat = VatRule.for(product.category)
    vat.prices_include_vat? ? 0 : vat.rate_cz
  end

  def grade_label(grade, product)
    return grade unless @de

    product.catalog_variants.find { |variant| variant.grade == grade }&.grade_de.presence || grade
  end

  def pricelist
    @pricelist ||= PricelistPrice.new
  end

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
