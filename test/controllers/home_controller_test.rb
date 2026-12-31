require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    get root_url
    assert_response :success
  end

  test "eshop defaults to the palivove category" do
    get eshop_url
    assert_response :success
    assert_select ".product-card", count: CatalogProduct.active.where(category: "palivove").count
  end

  test "eshop filters by category" do
    get eshop_url(category: "rezivo")
    assert_response :success
    assert_select ".product-card", count: CatalogProduct.active.where(category: "rezivo").count
  end

  test "eshop excludes inactive products" do
    get eshop_url(category: "palivove")
    assert_response :success
    assert_select "h4.product-title", text: catalog_products(:inactive_product).title, count: 0
  end

  test "eshop filters firewood by wood hardness" do
    get eshop_url(category: "palivove", wood: "mekke")
    assert_response :success
    assert_select "h4.product-title", text: catalog_products(:smrk).title
  end

  test "eshop lists products in the catalogue order set in the admin" do
    smrk = catalog_products(:smrk)
    dub = smrk.dup.tap { |p| p.update!(key: "dub", title: "Dub test", position: 5) }
    smrk.catalog_variants.first.dup.tap { |v| v.update!(catalog_product: dub, key: "dub-1") }

    get eshop_url(category: "palivove")
    assert_equal [smrk.title, "Dub test"], css_select("h4.product-title").map { |el| el.text.strip }

    dub.update!(position: -1)
    get eshop_url(category: "palivove")
    assert_equal ["Dub test", smrk.title], css_select("h4.product-title").map { |el| el.text.strip }
  end

  test "the home bestsellers follow what was ordered" do
    get root_url
    # The hand-picked akat, tramy, dub (only tramy is in the fixtures), then the rest.
    assert_includes css_select(".nejprodavanejsi-produkty-card").first.text, catalog_products(:tramy).title

    orders(:this_month).update!(items_snapshot: [{ product_key: "odkory", quantity: 1 }].to_json)
    get root_url
    titles = css_select(".nejprodavanejsi-produkty-card").map(&:text)
    assert_equal 3, titles.size
    assert_includes titles.first, catalog_products(:odkory).title
  end

  test "the e-shop's Nejprodávanější tab puts what sold most first" do
    smrk = catalog_products(:smrk)
    dub = smrk.dup.tap { |p| p.update!(key: "dub", title: "Dub test", position: 5) }
    smrk.catalog_variants.first.dup.tap { |v| v.update!(catalog_product: dub, key: "dub-1") }

    get eshop_url(category: "palivove", sort: "nejprodavanejsi")
    # Nothing sold: the hand-picked order (dub before smrk).
    assert_equal ["Dub test", smrk.title], css_select("h4.product-title").map { |el| el.text.strip }

    orders(:this_month).update!(items_snapshot: [{ product_key: "smrk", quantity: 3 }].to_json)
    get eshop_url(category: "palivove", sort: "nejprodavanejsi")
    assert_equal [smrk.title, "Dub test"], css_select("h4.product-title").map { |el| el.text.strip }
  end

  test "the home page holds up when only part of the shop is in stock" do
    lumber = CatalogVariant.joins(:catalog_product).where(catalog_products: { template: "lumber" })
    lumber.update_all(in_stock: false)
    get root_url
    assert_response :success
    assert_select ".quick-order-tab", count: 1
    assert_select ".quick-order-tab.active[data-kind=firewood]"

    CatalogVariant.update_all(in_stock: false)
    lumber.first.update_columns(in_stock: true)
    get root_url
    assert_response :success
    assert_select ".quick-order-tab", count: 1
    assert_select ".quick-order-tab.active[data-kind=lumber]"

    CatalogVariant.update_all(in_stock: false)
    get "/at"
    assert_response :success
    assert_select ".quick-order", count: 0
    assert_select ".hero-quick .hero-categories .top-categories-item", count: 3, message: "the rest of the hero stays"
  end

  test "the hero offers the quick order with what is in stock" do
    get root_url
    assert_select ".quick-order form[action=?]", quick_order_path
    assert_select ".quick-order-tab[data-kind=firewood]", text: "Palivové dřevo"
    assert_select ".quick-order-tab[data-kind=lumber]", text: "Stavební řezivo"
    assert_select ".quick-order-section[data-kind=firewood] .quick-order-columns span:not(.quick-order-position)", count: 4 do |captions|
      assert_equal %w[Varianta Druh Délka Množství], captions.map { |caption| caption.text.strip }
    end
    assert_select ".quick-order-columns .quick-order-position", count: 2, message: "each list has its item counter"
    assert_select ".hero-quick .hero-col-left .hero-lead .hero-reviews", count: 1, message: "the reviews stay under the intro"
    assert_select ".hero-quick .hero-col-left .hero-order .quick-order", count: 1
    assert_select ".hero-quick .hero-col-right .hero-promo + .hero-categories", count: 1, message: "the promo sits above the top categories"
    assert_select ".quick-order-links a", count: 1
    assert_select ".quick-order-links a[href=?]", eshop_path
    assert_select ".hero-quick .feature-text", text: "Rychlé dodání"
    assert_select ".hero-quick .hero-zkusenosti", text: "Již přes 30 let zkušeností"
    assert_select ".let-zkusenosti-section", count: 0, message: "the banner moved up into the hero"

    catalog = JSON.parse(css_select(".quick-order").first["data-quick-order-catalog-value"])
    smrk = catalog["firewood"].find { |product| product["title"] == "Smrk" }
    assert_equal "Měkké dřevo", smrk["hardness"]
    assert_equal false, smrk["hard"]
    assert_equal [catalog_variants(:smrk_kontejner_100cm).id], smrk["groups"]["kontejner"].map { |v| v["id"] }, "out of stock left out"
    assert_equal({ "id" => catalog_variants(:smrk_bedny).id, "price" => catalog_variants(:smrk_bedny).customer_price_czk, "exact" => true, "length" => "50 cm", "amount" => 1 },
                 smrk["groups"]["bedny"].first)
    assert_equal "100×100 mm", catalog["lumber"].find { |product| product["title"] == "Trámy" }["variants"].first["size"]
    assert_equal "czk", catalog["currency"]

    get "/at"
    assert_select ".quick-order-tab[data-kind=firewood]", text: "Brennholz"
    catalog = JSON.parse(css_select(".quick-order").first["data-quick-order-catalog-value"])
    assert_equal "eur", catalog["currency"]
    assert_equal "Fichte", catalog["firewood"].first["title"]
  end

  test "the quick order switches both lists on, as the inquiry form does, and has a button to add to each" do
    get root_url
    assert_select ".quick-order-tabs[role=group] .quick-order-tab[data-action='quick-order#toggle']", count: 2
    assert_select ".quick-order-section[data-kind=firewood] legend.quick-order-legend", text: "Palivové dřevo"
    assert_select ".quick-order-section[data-kind=lumber] legend.quick-order-legend", text: "Stavební řezivo"
    assert_select ".quick-order-add-any", text: "+ Přidat další položku"
    assert_select ".quick-order-add-kind[data-kind=firewood]", text: "+ Palivové dřevo"
    assert_select ".quick-order-add-kind[data-kind=lumber]", text: "+ Stavební řezivo"
    labels = JSON.parse(css_select(".quick-order").first["data-quick-order-labels-value"])
    assert_equal "Vlastní", labels["custom"]
  end

  test "the quick order offers the customer's own size of lumber and amount of firewood where the ceník prices it" do
    tramy = catalog_products(:tramy)
    tramy.catalog_variants.create!(key: "100-160-5000", width_mm: 100, height_mm: 160, length_label: "5 000 mm", in_stock: true, position: 1)
    PricelistItem.create!(category: "palivove_volne", subcategory: "Smrk", item_name: "1m", price: "1 300 Kč", price_de: "50 €")
    catalog_products(:smrk).catalog_variants.create!(key: "kontejner-100cm-5prm", variant_group: "kontejner", length_label: "100 cm", amount_value: 5, in_stock: true, position: 3)

    get root_url
    catalog = JSON.parse(css_select(".quick-order").first["data-quick-order-catalog-value"])
    lumber = catalog["lumber"].find { |product| product["title"] == "Trámy" }
    assert_equal({ "width" => [100, 100], "height" => [100, 160], "length" => [3000, 5000], "grades" => [nil], "per_m3" => { "" => 9800.0 }, "vat_rate" => 21 }, lumber["custom"])
    assert_equal({ "width" => 100, "height" => 100, "length_mm" => 3000, "grade" => nil }, lumber["variants"].first.slice("width", "height", "length_mm", "grade"))
    smrk = catalog["firewood"].find { |product| product["title"] == "Smrk" }
    assert_equal({ "groups" => { "kontejner" => { "100 cm" => { "min" => 5, "max" => 15, "czk" => 1300.0, "eur" => 50.0 } } }, "vat_rate" => 0 }, smrk["custom"],
                 "crates of one size have no own amount")
    assert_nil catalog["czk_per_eur"]

    tramy.update!(custom_sizes: false)
    get "/at"
    catalog = JSON.parse(css_select(".quick-order").first["data-quick-order-catalog-value"])
    assert_nil catalog["lumber"].find { |product| product["id"] == tramy.id }["custom"]
    assert_equal ExchangeRateService.czk_per_eur.to_f, catalog["czk_per_eur"]
  end

  test "the header leads to the custom order page" do
    get root_url
    assert_select ".desktop-nav a.nav-link[href=?]", objednavka_path, text: "Objednávka na míru"
    assert_select ".mobile-sidebar a.nav-link[href=?]", objednavka_path
    get "/at"
    assert_select ".desktop-nav a.nav-link[href=?]", "/at/objednavka", text: "Bestellung nach Maß"
  end

  test "the inquiry form moved from Kontakt to its own page" do
    get kontakt_url
    assert_select "#kalkulace-form", count: 0
    assert_select ".cenik-section"

    get objednavka_url
    assert_response :success
    assert_select "h1", text: "Objednávka na míru"
    assert_select "#kalkulace-form[action=?]", inquiries_path
    assert_select "title", text: /Objednávka na míru/
  end

  test "product pages render every display template" do
    %i[smrk tramy odkory].each do |name|
      product = catalog_products(name)
      get eshop_product_url(product.key)
      assert_response :success
      assert_select "h1", text: product.title
    end
  end

  test "product page breadcrumb links to the product's e-shop category" do
    get eshop_product_url(catalog_products(:tramy).key)
    assert_select "a.breadcrumb-item[href='/eshop?category=rezivo']", text: "Stavební řezivo"
  end

  test "truhlářské řezivo shows its own photo, without carousel arrows for a single picture" do
    get "/sortiment/truhlarske-rezivo"
    assert_response :success
    assert_select ".product-hero-carousel img[src*='truhlarske-rezivo']", count: 1
    assert_select ".product-hero-carousel img[src*='fosny']", count: 0
    assert_select ".product-hero-carousel .carousel-btn", count: 0

    get "/sortiment/stavebni-rezivo"
    assert_select ".product-hero-carousel .carousel-btn.next-btn", minimum: 1
  end

  test "lumber is priced per piece, not per m³" do
    get eshop_product_url(catalog_products(:tramy).key)
    assert_select ".inventory-price", text: /10 285 Kč \/ ks/
    assert_select ".inventory-price", text: /m3|m³/, count: 0

    get "/at/eshop/#{catalog_products(:tramy).key}"
    assert_select ".inventory-price", text: /Stk\./
  end

  test "icon-only add-to-cart button keeps an accessible label" do
    get eshop_product_url(catalog_products(:tramy).key)
    assert_select "form.add-to-cart-form button[type=submit][aria-label=?][title=?] svg", "Do košíku", "Do košíku"
  end

  test "product created in the admin gets a detail page without code changes" do
    product = CatalogProduct.create!(key: "prkna-iii", template: "lumber", category: "rezivo", title: "Prkna III")
    product.catalog_variants.create!(key: "iii-3000", grade: "III. jakostní třída", length_label: "3 000 mm", price_czk: 4_000)

    get eshop_product_url(product.key)
    assert_response :success
    assert_select "h1", text: "Prkna III"
    assert_select ".spec-value", text: "III. jakostní třída"
  end

  test "inactive and unknown products are not found" do
    get eshop_product_url(catalog_products(:inactive_product).key)
    assert_response :not_found

    get eshop_product_url("neexistuje")
    assert_response :not_found
  end

  test "kontakt ceník follows the admin order and only keeps formatting tags" do
    pricelist_items(:tramy).update!(position: -1, price: "9 800 Kč / m<sup>3</sup><script>alert(1)</script>")

    get kontakt_url
    assert_select "#cenik .cenik-group:first-of-type tr:first-child td:first-child", text: /\ATrámy/
    assert_select "#cenik sup", minimum: 1
    assert_select "#cenik script", count: 0
  end

  test "the kontakt ceník says next to each wood and item whether it is available" do
    pricelist_items(:fosny).update!(available: false) # not in the e-shop: its own checkbox
    PricelistItem.create!(category: "palivove_volne", subcategory: "Jasan / Dub", item_name: "50cm", price: "2 030 Kč", available: false)

    get kontakt_url
    assert_select ".cenik-table td", text: /Fošny\s*Nedostupné/
    assert_select ".cenik-table td", text: /Trámy\s*Dostupné/
    assert_select ".cenik-subtitle", text: /Jasan \/ Dub\s*Částečně dostupné/
    assert_select ".cenik-table td", text: /50cm\s*Nedostupné/
    assert_select ".cenik-subtitle .cenik-availability-partial"

    get "/at/kontakt"
    assert_select ".cenik-table td", text: /Balken\s*Verfügbar/
  end

  test "ceník rows sold in the e-shop follow its Skladem ticks" do
    pricelist_items(:tramy).update!(available: true)
    catalog_variants(:tramy_variant).update!(in_stock: false)
    PricelistItem.create!(category: "palivove_volne", subcategory: "Smrk / Borovice / Modřín", item_name: "1m", price: "1 320 Kč", available: false)

    get kontakt_url
    assert_select ".cenik-table td", text: /Trámy\s*Nedostupné/ # the e-shop says no, whatever the checkbox
    assert_select ".cenik-subtitle", text: /Smrk \/ Borovice \/ Modřín\s*Dostupné/ # the 1 m container is in stock
  end

  test "the kontakt ceník shows the delivery price the shop charges" do
    get kontakt_url
    assert_select ".cenik-sluzba-box", text: "40 Kč / km"

    Setting.create!(key: "delivery_czk_per_km", value: "55")
    get kontakt_url
    assert_select ".cenik-sluzba-box", text: "55 Kč / km"
    assert_select ".cenik-sluzba-box", text: /35/, count: 0
  end

  test "the custom order page renders the kalkulace form with both category field sets" do
    get objednavka_url
    assert_response :success
    assert_select "fieldset.kalkulace-fields-section", count: InquiryFormOption::CATEGORIES.size
    assert_select "select[name='items[palivove][varianta][]'] option", text: inquiry_form_options(:palivove_varianta_skladane).value
    assert_select "select[name='items[stavebni][polozka][]'] option", text: inquiry_form_options(:stavebni_polozka_tram).value
  end

  test "the custom order page only offers the custom option on palivove's mnozstvi field" do
    get objednavka_url
    assert_response :success

    assert_select "select[name='items[palivove][varianta][]'] option[value='__custom__']", count: 0
    assert_select "select[name='items[palivove][druh][]'] option[value='__custom__']", count: 0
    assert_select "select[name='items[palivove][delka][]'] option[value='__custom__']", count: 0
    assert_select "select[name='items[palivove][mnozstvi][]'] option[value='__custom__']", count: 1

    assert_select "select[name='items[stavebni][polozka][]'] option[value='__custom__']", count: 1
    assert_select "select[name='items[stavebni][delka][]'] option[value='__custom__']", count: 1
    assert_select "select[name='items[stavebni][vyska][]'] option[value='__custom__']", count: 1
    assert_select "select[name='items[stavebni][sirka][]'] option[value='__custom__']", count: 1
  end

  test "phone numbers and e-mail are clickable in header, footer and mobile sidebar" do
    get root_url
    assert_select ".contact-header a[href=?]", "tel:+420602446339"
    assert_select ".contact-header a[href=?]", "mailto:stepan.merta@seznam.cz"
    assert_select ".sidebar-contact a[href=?]", "tel:+420602446339"
    assert_select ".sidebar-contact a[href=?]", "mailto:stepan.merta@seznam.cz"
    assert_select "footer a[href=?]", "tel:+420602446339"
    assert_select "footer a[href=?]", "tel:+420515235527"
    assert_select "footer a[href=?]", "mailto:stepan.merta@seznam.cz"
  end

  test "contact page phone numbers are tel links" do
    get kontakt_url
    assert_select ".kontakt-list-items a[href=?]", "tel:+420602446339"
    assert_select ".kontakt-list-items a[href=?]", "tel:+420515235527"
  end

  test "firewood page: container cards say loose or stacked by the wood, crates are listed separately" do
    product = catalog_products(:smrk)
    product.catalog_variants.create!(key: "kontejner-33cm-10prm", variant_group: "kontejner", length_label: "33 cm", amount_value: 10, price_czk: 1500)
    catalog_variants(:smrk_kontejner_100cm).update!(stacked: true)

    get eshop_product_url(product.key)
    assert_response :success

    container = css_select("#section-kontejner .inventory-card").to_h do |card|
      values = card.css(".spec-value").map { |v| v.text.strip }
      [values[1], values[0]] # length => "Sypané" / "Skládané"
    end
    assert_equal "Skládané", container["100 cm"]
    assert_equal "Sypané", container["33 cm"]

    crates = css_select("#section-bedny .inventory-card .spec-value:first-child").map { |v| v.text.strip }
    assert_equal ["Skládané"], crates.uniq
  end

  test "firewood page headings: neutral 'available variants' on top, only crates below" do
    get eshop_product_url(catalog_products(:smrk).key)

    assert_select "#section-kontejner h2.section-title", text: "Dostupné varianty"
    assert_select "#section-bedny h2.section-title", text: "Palivové dřevo v bednách"
    assert_no_match(/Volně ložené/, response.body)
  end

  test "the German firewood page uses German labels" do
    catalog_variants(:smrk_kontejner_100cm).update!(stacked: true)

    get "/at/eshop/#{catalog_products(:smrk).key}"

    assert_select "#section-kontejner h2.section-title", text: "Verfügbare Varianten"
    assert_select "#section-kontejner .spec-value", text: "Gestapelt"
    assert_select "#section-bedny h2.section-title", text: "Brennholz in Kisten"
  end

  test "firewood page: loose 14 prm and stacked 13 prm wood share the last row, with no header boxes" do
    product = CatalogProduct.create!(key: "testovaci-drevo", template: "firewood", category: "palivove", title: "Testovací", active: true)
    [["100 cm", true, 13], ["50 cm", true, 13], ["33 cm", false, 14], ["25 cm", false, 14]].each_with_index do |(length, stacked, amount), index|
      product.catalog_variants.create!(key: "v#{index}", variant_group: "kontejner", stacked: stacked, length_label: length,
                                       amount_value: amount, price_czk: 1000, position: index)
    end

    get eshop_product_url(product.key)

    assert_select ".row-header, .col-header, [data-corner]", count: 0
    assert_equal ["0"], css_select("#section-kontejner .matrix-cell").map { |c| c["data-row"] }.uniq
    cards = css_select("#section-kontejner .inventory-card").map { |c| c.css(".spec-value").map { |v| v.text.strip } }
    assert_equal [["Skládané", "100 cm", "13 PRM"], ["Skládané", "50 cm", "13 PRM"],
                  ["Sypané", "33 cm", "14 PRM"], ["Sypané", "25 cm", "14 PRM"]], cards
  end

  test "a product page takes the same number of queries however many variants have photos" do
    { "firewood" => ->(i) { { variant_group: "kontejner", length_label: "#{20 + i} cm", amount_value: 10 } },
      "lumber" => ->(i) { { grade: "I. jakostní třída", length_label: "#{i} 000 mm" } },
      "simple_variant" => ->(_) { {} } }.each do |template, attributes|
      product = CatalogProduct.create!(key: "fotky-#{template}", template: template, category: "zbytky", title: "Fotky", active: true)
      add_variants = ->(range) do
        range.each do |index|
          variant = product.catalog_variants.create!(key: "v#{index}", price_czk: 1000, position: index, **attributes.(index))
          variant.image.attach(io: StringIO.new(File.binread(image_file("png").path)), filename: "v.png", content_type: "image/png")
        end
      end

      add_variants.(1..2)
      few = count_queries { get eshop_product_url(product.key) }
      add_variants.(3..8)
      many = count_queries { get eshop_product_url(product.key) }

      assert_response :success
      assert_select "img.inventory-img", 8
      assert_equal few, many, "#{template}: queries grew with the number of variants"
    end
  end

  test "on phones the account link lives in the menu: log in, or my account once signed in" do
    get root_url
    assert_select ".mobile-sidebar .sidebar-bottom a.sidebar-account[href=?]", login_path, text: "Přihlásit se"
    assert_select ".site-header a.account-btn[href=?]", login_path

    post session_path, params: { email_address: "admin@piladerflice.cz", password: "correct-horse-battery" }
    get "/at"
    assert_select ".mobile-sidebar .sidebar-bottom a.sidebar-account[href=?]", "/at/muj-ucet", text: "Mein Konto"
  end

  test "the inquiry form asks for name, then contact, then address, in reading order" do
    get objednavka_url

    labels = css_select("#kalkulace-form .kalkulace-grid-2 > .form-group label").map { |l| l.text.strip }
    assert_equal ["Jméno", "Příjmení", "E-mail", "Telefon", "Ulice", "Číslo popisné", "Město", "PSČ"], labels
    assert_select "input[name=jmeno][autocomplete=given-name]"
    assert_select "input[name=psc][autocomplete=postal-code]"
  end

  test "a firewood page has a filter built from its own variants" do
    product = CatalogProduct.create!(key: "filtr-drevo", template: "firewood", category: "palivove", title: "Filtr", active: true)
    [["33 cm", false, 10], ["50 cm", true, 5]].each_with_index do |(length, stacked, amount), index|
      product.catalog_variants.create!(key: "k#{index}", variant_group: "kontejner", stacked: stacked, length_label: length,
                                       amount_value: amount, price_czk: 1000, position: index)
    end
    product.catalog_variants.create!(key: "b1", variant_group: "bedny", stacked: true, length_label: "25 cm", amount_value: 1, price_czk: 900, position: 9)

    get eshop_product_url(product.key)

    assert_select "details.variant-filter:not([open]) summary", text: /Filtr/ # closed until clicked
    assert_equal %w[loose stacked], css_select(".variant-filter input[name=kind]").map { |i| i["value"] }
    assert_equal %w[1 5 10], css_select(".variant-filter input[name=amount]").map { |i| i["value"] }
    assert_equal ["50 cm", "33 cm", "25 cm"], css_select(".variant-filter input[name=length]").map { |i| i["value"] }
    assert_select ".inventory-card[data-kind=loose][data-amount='10'][data-length='33 cm']"
    assert_select "#section-bedny .inventory-card[data-kind=stacked][data-amount='1'][data-length='25 cm']"
  end

  test "a lumber page has the same filter, built from its own sizes, lengths and grades" do
    product = CatalogProduct.create!(key: "filtr-rezivo", template: "lumber", category: "rezivo", title: "Filtr řezivo", active: true)
    [[120, 40, "5 000 mm"], [100, 100, "3 000 mm"], [120, 40, "4 000 mm"]].each_with_index do |(width, height, length), index|
      product.catalog_variants.create!(key: "v#{index}", width_mm: width, height_mm: height, length_label: length,
                                       grade: "I. jakostní třída", price_czk: 8500, position: index)
    end

    get eshop_product_url(product.key)

    assert_select "details.variant-filter:not([open]) summary", text: /Filtr/ # closed until clicked
    assert_equal %w[100 120], css_select(".variant-filter input[name=width]").map { |i| i["value"] }
    assert_equal %w[40 100], css_select(".variant-filter input[name=height]").map { |i| i["value"] }
    assert_equal ["3 000 mm", "4 000 mm", "5 000 mm"], css_select(".variant-filter input[name=length]").map { |i| i["value"] }
    assert_select ".variant-filter input[name=grade]", count: 0 # one grade only: nothing to filter
    assert_select ".inventory-card[data-width='120'][data-height='40'][data-length='4 000 mm']"
    assert_select ".dimension-filter", count: 0
    assert_select "#lumberGrid.simple-grid-3 > .inventory-card", count: 3
    assert_select ".row-header, .col-header", count: 0
  end

  test "a lumber page with a single variant has no filter" do
    product = CatalogProduct.create!(key: "jeden", template: "lumber", category: "rezivo", title: "Jeden", active: true)
    product.catalog_variants.create!(key: "v", width_mm: 100, height_mm: 100, length_label: "3 000 mm", price_czk: 8500)

    get eshop_product_url(product.key)
    assert_select ".variant-filter", count: 0
  end

  test "each box in the inquiry form carries its own name for phones" do
    get objednavka_url

    assert_equal %w[Varianta Druh Délka Množství],
                 css_select("[data-category=palivove] .kalkulace-row .kalkulace-field-label").map { |l| l.text.strip }
  end

  test "pictures further down the page load lazily, the main one straight away" do
    get eshop_product_url(catalog_products(:smrk).key)

    assert_select "header img.logo[loading=eager]"
    assert_select "img.inventory-img[loading=lazy]"
    assert_select "footer img[loading=lazy]"
  end

  private

  def count_queries(&block)
    count = 0
    counter = ->(*, payload) { count += 1 unless payload[:name].in?(["SCHEMA", "TRANSACTION"]) || payload[:cached] }
    ActiveSupport::Notifications.subscribed(counter, "sql.active_record", &block)
    count
  end
end
