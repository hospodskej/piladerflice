require "test_helper"

class CartItemsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @variant = catalog_variants(:tramy_variant)
  end

  test "create adds the variant to the cart" do
    post cart_items_path, params: { catalog_variant_id: @variant.id }

    assert_redirected_to root_path
    assert_equal 1, session[:cart].size
    added = session[:cart].values.first
    assert_equal @variant.catalog_product.key, added["product_key"]
    assert_equal @variant.customer_price_czk, added["unit_price_czk"]
  end

  test "cart lines carry labels for the phone layout" do
    post cart_items_path, params: { catalog_variant_id: @variant.id }
    get cart_path
    assert_select ".checkout-cart-row:not(.checkout-cart-header)" do
      assert_select ".col-qty[data-label=?]", "Množství"
      assert_select ".col-unit-price[data-label=?]", "Jednotková cena"
      assert_select ".col-price-excl[data-label=?]", "Cena bez DPH"
      assert_select ".col-price-incl[data-label=?]", "Cena s DPH"
    end
  end

  test "create 404s for a variant belonging to an inactive product" do
    post cart_items_path, params: { catalog_variant_id: catalog_variants(:inactive_variant).id }
    assert_response :not_found
  end

  test "create 404s for an unknown variant id" do
    post cart_items_path, params: { catalog_variant_id: 0 }
    assert_response :not_found
  end

  test "update sets an existing line's quantity" do
    post cart_items_path, params: { catalog_variant_id: @variant.id }
    line_id = session[:cart].keys.first

    patch cart_item_path(line_id), params: { quantity: "5" }

    assert_redirected_to cart_path
    assert_equal 5, session[:cart][line_id]["quantity"]
  end

  test "update removes the line when quantity drops to zero" do
    post cart_items_path, params: { catalog_variant_id: @variant.id }
    line_id = session[:cart].keys.first

    patch cart_item_path(line_id), params: { quantity: "0" }

    assert_redirected_to cart_path
    assert_not session[:cart].key?(line_id)
  end

  test "destroy removes a line from the cart" do
    post cart_items_path, params: { catalog_variant_id: @variant.id }
    line_id = session[:cart].keys.first

    delete cart_item_path(line_id)

    assert_redirected_to cart_path
    assert_not session[:cart].key?(line_id)
  end

  test "the cart icon shows how many pieces are in the cart, and keeps up with changes" do
    get root_path
    assert_select ".cart-btn .cart-count", 0
    assert_select ".cart-btn[aria-label=?]", "Košík"

    post cart_items_path, params: { catalog_variant_id: @variant.id }, as: :turbo_stream
    assert_select ".cart-btn .cart-count", "1"

    line_id = session[:cart].keys.first
    patch cart_item_path(line_id), params: { quantity: "4" }, as: :turbo_stream
    assert_select ".cart-btn .cart-count", "4"
    assert_select ".cart-btn[aria-label=?]", "Košík, počet kusů: 4"

    patch cart_item_path(line_id), params: { quantity: "150" }
    get root_path
    assert_select ".cart-btn .cart-count", "99+"

    delete cart_item_path(line_id), as: :turbo_stream
    assert_select ".cart-btn .cart-count", 0
  end

  test "the quick order puts several variants in the cart at once" do
    post quick_order_path, params: { items: [
      { catalog_variant_id: catalog_variants(:smrk_bedny).id, quantity: 3 },
      { catalog_variant_id: @variant.id, quantity: 2 }
    ] }

    assert_redirected_to cart_path
    assert_equal "Vloženo do košíku. Dopravu a údaje doplníte v dalších krocích.", flash[:notice]
    assert_equal({ catalog_variants(:smrk_bedny).id.to_s => 3, @variant.id.to_s => 2 },
                 session[:cart].transform_values { |line| line["quantity"] })
  end

  test "the quick order skips what isn't for sale and caps the amount" do
    post quick_order_path, params: { items: [
      { catalog_variant_id: catalog_variants(:smrk_kontejner_50cm_out_of_stock).id, quantity: 1 },
      { catalog_variant_id: catalog_variants(:inactive_variant).id, quantity: 1 },
      { catalog_variant_id: 0, quantity: 1 },
      { catalog_variant_id: @variant.id, quantity: 0 },
      { catalog_variant_id: catalog_variants(:smrk_bedny).id, quantity: 5000 }
    ] }

    assert_redirected_to cart_path
    assert_equal({ catalog_variants(:smrk_bedny).id.to_s => CartItemsController::QUICK_ORDER_MAX_QUANTITY },
                 session[:cart].transform_values { |line| line["quantity"] })
  end

  test "the quick order with nothing to add goes back with a message" do
    post quick_order_path, params: { items: [{ catalog_variant_id: catalog_variants(:smrk_kontejner_50cm_out_of_stock).id, quantity: 1 }] },
                           headers: { "HTTP_REFERER" => root_url }

    assert_redirected_to root_url
    assert_equal "Vybrané zboží už není skladem. Vyberte prosím jiné.", flash[:alert]
    assert_nil session[:cart].presence
  end

  # As the home page's rows send them: every field, blank where not used.
  def quick_row(fields)
    CustomLine::FIELDS.index_with { "" }.merge(catalog_variant_id: "", quantity: 1).merge(fields)
  end

  test "the quick order puts lines in the customer's own size in the cart, priced from the ceník" do
    tramy = catalog_products(:tramy)
    tramy.catalog_variants.create!(key: "100-160-5000", width_mm: 100, height_mm: 160, length_label: "5 000 mm", in_stock: true, position: 1)

    post quick_order_path, params: { items: [
      quick_row(quantity: 2, product_id: tramy.id, width_mm: 100, height_mm: 120, length_mm: 4500),
      quick_row(catalog_variant_id: catalog_variants(:smrk_bedny).id, quantity: 3),
      quick_row(product_id: tramy.id, width_mm: 300, height_mm: 120, length_mm: 4500)
    ] }

    assert_redirected_to cart_path
    assert_equal [ "custom-tramy-100x120x4500", catalog_variants(:smrk_bedny).id.to_s ], session[:cart].keys, "the cut out of range is left out"
    custom = session[:cart]["custom-tramy-100x120x4500"]
    assert_equal 2, custom["quantity"]
    assert_equal 640, custom["unit_price_czk"], "0.054 m³ × 9 800 Kč + 21 % VAT"
    assert_nil custom["catalog_variant_id"]
    assert_equal({ "product_id" => tramy.id, "width_mm" => 100, "height_mm" => 120, "length_mm" => 4500 }, custom["custom"])

    get cart_path
    assert_select ".cart-item-desc", text: "Trámy, Na míru, 4 500 mm, 100×120 mm"
  end

  test "the same cut twice adds up, and the cut of a variant in stock goes in as the variant" do
    tramy = catalog_products(:tramy)
    tall = tramy.catalog_variants.create!(key: "100-160-5000", width_mm: 100, height_mm: 160, length_label: "5 000 mm", in_stock: true, position: 1)

    post quick_order_path, params: { items: [
      quick_row(product_id: tramy.id, width_mm: 100, height_mm: 120, length_mm: 4500),
      quick_row(quantity: 4, product_id: tramy.id, width_mm: 100, height_mm: 120, length_mm: 4500),
      quick_row(product_id: tramy.id, width_mm: 100, height_mm: 160, length_mm: 5000)
    ] }

    assert_equal({ "custom-tramy-100x120x4500" => 5, tall.id.to_s => 1 }, session[:cart].transform_values { |line| line["quantity"] })

    patch cart_item_path("custom-tramy-100x120x4500"), params: { quantity: "2" }
    assert_equal 2, session[:cart]["custom-tramy-100x120x4500"]["quantity"]
    delete cart_item_path("custom-tramy-100x120x4500")
    assert_equal [ tall.id.to_s ], session[:cart].keys
  end
end
