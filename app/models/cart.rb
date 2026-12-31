class Cart
  include Rails.application.routes.url_helpers

  SESSION_KEY = :cart
  DISCOUNT_KEY = :discount_code

  def initialize(session)
    @session = session
    @session[SESSION_KEY] ||= {}
  end

  def add(catalog_variant, quantity = 1)
    quantity = quantity.to_i
    quantity = 1 if quantity < 1

    id = catalog_variant.id.to_s
    line = @session[SESSION_KEY][id]

    if line
      line["quantity"] += quantity
    else
      @session[SESSION_KEY][id] = {
        "catalog_variant_id" => catalog_variant.id,
        "product_key" => catalog_variant.catalog_product.key,
        "image" => image_url_for(catalog_variant),
        "unit_price_czk" => catalog_variant.customer_price_czk,
        # Only a € price typed in the admin; otherwise converted when shown.
        "unit_price_eur" => (price = catalog_variant.customer_price).exact_eur? ? price.eur.to_s("F") : nil,
        "category" => catalog_variant.catalog_product.category,
        "specs" => catalog_variant.to_cart_specs,
        "quantity" => quantity
      }
    end

    id
  end

  # A quick order line in the customer's own size or amount (CustomLine).
  def add_custom(line, quantity = 1)
    quantity = [quantity.to_i, 1].max
    id = line.key
    entry = @session[SESSION_KEY][id]

    if entry
      entry["quantity"] += quantity
    else
      price = line.price
      @session[SESSION_KEY][id] = {
        "catalog_variant_id" => nil,
        "custom" => line.to_h,
        "product_key" => line.product.key,
        "image" => image_path(line.product.image),
        "unit_price_czk" => price.czk,
        "unit_price_eur" => (price.eur.to_s("F") if price.exact_eur?),
        "category" => line.product.category,
        "specs" => line.specs,
        "quantity" => quantity
      }
    end

    id
  end

  def items
    @session[SESSION_KEY].map { |id, attrs| CartLineItem.new(id, attrs) }
  end

  def find(id)
    attrs = @session[SESSION_KEY][id]
    attrs && CartLineItem.new(id, attrs)
  end

  def update_quantity(id, quantity)
    quantity = quantity.to_i

    if quantity <= 0
      remove(id)
    elsif @session[SESSION_KEY][id]
      @session[SESSION_KEY][id]["quantity"] = quantity
    end
  end

  def remove(id)
    @session[SESSION_KEY].delete(id)
  end

  def empty?
    @session[SESSION_KEY].empty?
  end

  def total_quantity
    items.sum(&:quantity)
  end

  def subtotal_czk
    items.sum(&:line_total_czk)
  end

  # Goods before the discount, in Kč and €.
  def subtotal
    Money.sum(items.map(&:line_total))
  end

  def discount_amount
    discount_applied? ? discount.amount(subtotal) : Money.zero
  end

  # Goods after the discount, in Kč and €.
  def total
    subtotal - discount_amount
  end

  # The VAT split in € (to the cent), for the Austrian site.
  def vat_breakdown_eur(country:, delivery_eur: 0)
    VatBreakdown.new(
      lines: items.map { |item| [item.category, item.line_total.eur] },
      country: country, discount_czk: discount_amount.eur, delivery_czk: delivery_eur, precision: 2
    )
  end

  # How much of the cart (after the discount, plus delivery) is VAT, at the
  # rates of the country the goods go to.
  def vat_breakdown(country:, delivery_czk: 0)
    VatBreakdown.new(
      lines: items.map { |item| [item.category, item.line_total_czk] },
      country: country, discount_czk: discount_czk, delivery_czk: delivery_czk
    )
  end

  # TODO: Minimální objednávka - minimum order with a progress bar in the
  # cart ("Zbývá 701,20 Kč do minimálního nákupu"). Štěpán wants it but
  # says it still needs thinking through. Open questions before building it:
  # - Is the minimum in Kč or in PRM / m³?
  # - Does it depend on distance (bands by km from Derflice)? If so, the bar
  #   can only show once the customer has typed a place in "Kam vozíme?".
  # - Does personal pickup in Derflice have a minimum?
  # - Under the minimum: block "Pokračovat", or just warn?
  # Goods after the discount code, incl. VAT.
  def total_czk
    subtotal_czk - discount_czk
  end

  # Applies a code typed in the cart. Returns nil, or why it can't be used
  # (a key under cart.discount_errors); an unusable code isn't kept.
  def apply_discount(code)
    discount = DiscountCode.lookup(code)
    reason = discount ? discount.unusable_reason(subtotal_czk) : :not_found
    return reason if reason

    @session[DISCOUNT_KEY] = discount.code
    @discount = discount
    nil
  end

  def remove_discount
    @session.delete(DISCOUNT_KEY)
    @discount = nil
  end

  # The code kept in the cart, even when it has stopped applying (say the
  # goods dropped under its minimum); see discount_unusable_reason.
  def discount
    return @discount if defined?(@discount)

    @discount = DiscountCode.lookup(@session[DISCOUNT_KEY])
  end

  def discount_unusable_reason
    discount&.unusable_reason(subtotal_czk)
  end

  def discount_applied?
    discount.present? && discount_unusable_reason.nil?
  end

  def discount_czk
    discount_applied? ? discount.amount_for(subtotal_czk) : 0
  end

  def clear
    @session[SESSION_KEY] = {}
    remove_discount
  end

  private

  def image_url_for(catalog_variant)
    image_path(catalog_variant.image.attached? ? catalog_variant.image : catalog_variant.catalog_product.image)
  end

  def image_path(attachment)
    rails_blob_path(attachment, only_path: true) if attachment.attached?
  end
end
