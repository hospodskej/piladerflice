class HomeController < ApplicationController
  # The "Nejprodávanější" order until there are enough orders to go by.
  HOME_BESTSELLER_FALLBACK = %w[akat tramy dub].freeze
  ESHOP_BESTSELLER_FALLBACK = %w[buk dub smrk tramy fosny late piliny odkory stepka okrasne_kamenivo].freeze

  def index
    @hero_promo = Promo.weekly_pick
    @quick_order = QuickOrderCatalog.new
    @sluzby = Service.all
    @zajimavosti = FaqItem.ordered.with_attached_image.to_a
    @faq_categories = FaqCategory.ordered.includes(:questions).select { |category| category.questions.any? }
    @produkty = Product.all
    @google_reviews = Review.ordered
    @bestseller_products = Bestsellers.sort(
      CatalogProduct.active.with_starting_price.with_attached_image.includes(:catalog_variants).to_a, fallback: HOME_BESTSELLER_FALLBACK
    ).first(3)
  end

  def kontakt
    pricelist = PricelistItem.ordered.group_by(&:category)
    @stavebni_data = pricelist.fetch("stavebni", [])
    @palivove_volne_groups = pricelist.fetch("palivove_volne", []).group_by(&:subcategory_i18n)
    @palivove_skladane_groups = pricelist.fetch("palivove_skladane", []).group_by(&:subcategory_i18n)
    @vyrobni_zbytky = pricelist.fetch("zbytky", [])
    @kamenivo_item = pricelist.fetch("kamenivo", []).first
    @sluzby_cenik = pricelist.fetch("sluzby", [])
  end

  # The custom order form ("Objednávka na míru"): an inquiry, priced by
  # Štěpán, for what the e-shop doesn't sell as it is.
  def objednavka
    @kalkulace_options = InquiryFormOption.ordered.group_by(&:category).transform_values { |options| options.group_by(&:field) }
  end

  def sluzby
    @sluzby_page_data = Service.where("button_path LIKE ?", "/sluzby%")
  end

  def sortiment
    @kategorie = Product.all
  end

  def palivove_drevo
    render "home/sortiment/palivove_drevo"
  end

  def stavebni_rezivo
    render "home/sortiment/stavebni_rezivo"
  end

  def truhlarske_rezivo
    render "home/sortiment/truhlarske_rezivo"
  end

  def sortiment_okrasne_kamenivo
    render "home/sortiment/okrasne_kamenivo"
  end

  def vyrobni_zbytky
    render "home/sortiment/vyrobni_zbytky"
  end

  def eshop
    render template: "home/eshop"
  end

  def product
    # Every variant's photo in the same go: one query instead of one per variant.
    @product = CatalogProduct.active.with_attached_image
      .includes(catalog_variants: { image_attachment: :blob })
      .find_by!(key: params[:key])
  end
end
