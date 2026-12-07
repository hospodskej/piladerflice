module HomeHelper
  CATEGORY_BREADCRUMB_KEYS = {
    "palivove" => "breadcrumbs.palivove_drevo",
    "rezivo" => "breadcrumbs.stavebni_rezivo",
    "zbytky" => "breadcrumbs.vyrobni_zbytky",
    "kamenivo" => "breadcrumbs.okrasne_kamenivo"
  }.freeze

  # Ceník values are typed in the admin and may contain formatting like
  # m<sup>3</sup>; allow only such tags, never scripts or attributes.
  def pricelist_html(text)
    sanitize(text, tags: %w[sup sub br strong em], attributes: [])
  end

  # "Dostupné" (green) / "Nedostupné" (red) next to a price-list item or a
  # wood; for a group of items (one wood in several lengths) "Částečně
  # dostupné" (orange) when only some are in stock.
  def pricelist_availability(items)
    items = Array(items)
    status = if items.all?(&:available_now?) then "available"
             elsif items.none?(&:available_now?) then "unavailable"
             else "partial"
             end
    tag.span(t("kontakt.availability.#{status}"), class: "cenik-availability cenik-availability-#{status}")
  end

  # "Tvrdé dřevo" / "Měkké dřevo" next to a wood in the price list (Admin >
  # Ceník), nothing when it isn't set.
  def pricelist_hardness(items)
    hardness = Array(items).filter_map(&:hardness).first
    return "".html_safe unless hardness

    tag.span(t("kontakt.hardness.#{hardness}"), class: "cenik-hardness cenik-hardness-#{hardness}")
  end

  # Texts from the database with simple formatting (line breaks, bold): the
  # same short list of tags, so a stored text can never carry a script.
  alias_method :formatted_text, :pricelist_html

  # A text typed in an admin text box: each Enter becomes a line break.
  def multiline_text(text)
    formatted_text(text.to_s.gsub(/\r?\n/, "<br>"))
  end

  def product_breadcrumb_items(product)
    title = product.title_i18n
    category = t(CATEGORY_BREADCRUMB_KEYS.fetch(product.category))

    items = [[t("breadcrumbs.eshop"), "/eshop"]]
    items << [category, "/eshop?category=#{product.category}"] unless category == title
    items << [title, "#"]
  end
end
