module ApplicationHelper
  # Sets the page <title> and <meta name="description"> from the `meta.<key>`
  # translations (or from explicit values for dynamic pages such as products).
  # Pages without a description (cart, account...) only get a title.
  def page_meta(key, title: nil, description: nil, brand_only_title: false)
    title ||= t("meta.#{key}.title")
    description ||= I18n.t("meta.#{key}.description", default: nil)

    content_for :title, (brand_only_title ? title : "#{title} | #{t('site.name')}")
    if description.present?
      content_for :description, description.to_s.squish.truncate(160, separator: " ")
      @indexable_page = true
    end
    nil
  end

  # The signed-in user's profile picture. The checksum in the URL changes
  # whenever the picture does, so browsers can cache it for a long time.
  def avatar_image_tag(user, **options)
    return unless user&.avatar&.attached?

    image_tag avatar_path(v: user.avatar.blob.checksum.first(12)), alt: t("auth.avatar_alt"), **options
  end

  def image_tag_if_attached(attachment, **options)
    return unless attachment&.attached?
    return unless attachment.blob&.persisted?

    # locale: nil keeps the language out of the image address (storage URLs
    # aren't language-specific and shouldn't get "?locale=de").
    image_tag(rails_storage_proxy_path(attachment.blob, locale: nil), **options)
  end

  # "od 1 260 Kč / PRM" (firewood, per PRM) or "od 188 Kč" on a product card.
  def starting_price_label(product)
    return "---" unless product.starting_price_czk

    label = "#{t('common.price_from')} #{ExchangeRateService.display_amount(product.customer_starting_price)}"
    product.priced_per_unit? ? "#{label} / #{t('common.per_m3')}" : label
  end

  # "skladem" (green) or "není skladem" (red) on a product card.
  def product_stock_label(product, tag_name: :p, css_class: "product-stock")
    in_stock = product.in_stock?
    content_tag(tag_name, t(in_stock ? "common.stock" : "common.out_of_stock"),
                class: [css_class, ("is-out-of-stock" unless in_stock)])
  end

  # A picture built into the pages, or its replacement uploaded in Admin >
  # Obrázky na webu (SiteImage): pass the result to image_tag.
  def site_image(path)
    replacement = SiteImage.replacements[path.to_s]
    replacement ? rails_storage_proxy_path(replacement.image.blob, locale: nil) : path
  end

  def image_tag_with_fallback(attachment, fallback, **options)
    tag = image_tag_if_attached(attachment, **options)
    return tag if tag
    return image_tag(site_image(fallback), **options) if fallback.is_a?(String)

    image_tag_if_attached(fallback, **options)
  end

  # "1 chyba", "3 chyby", "5 chyb": pluralize only knows English plurals
  # and printed "2 chyba".
  def error_count(count)
    word = case count
           when 1 then "chyba"
           when 2..4 then "chyby"
           else "chyb"
           end
    "#{count} #{word}"
  end
end
