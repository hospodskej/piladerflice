require "test_helper"

# "Nic skladem" in the admin marks a whole product unavailable: its cards
# say "Není skladem" and its ceník rows "Nedostupné".
class ProductStockTest < ActionDispatch::IntegrationTest
  setup do
    post session_path, params: { email_address: "admin@piladerflice.cz", password: "correct-horse-battery" }
    @smrk = catalog_products(:smrk)
  end

  test "all variants in or out of stock at once" do
    patch stock_admin_catalog_product_path(@smrk, in_stock: false)
    assert_redirected_to edit_admin_catalog_product_path(@smrk)
    assert @smrk.catalog_variants.reload.none?(&:in_stock?)

    get "/eshop?category=palivove"
    assert_select ".product-card", text: /Smrk/ do
      assert_select ".product-stock.is-out-of-stock", "Není skladem"
    end
    assert_equal false, PricelistEshopStock.new.available?(
      PricelistItem.new(category: "palivove_volne", subcategory: "Smrk", item_name: "1m", price: "1 Kč")
    )

    patch stock_admin_catalog_product_path(@smrk, in_stock: true)
    assert @smrk.catalog_variants.reload.all?(&:in_stock?)
    get "/eshop?category=palivove"
    assert_select ".product-card", text: /Smrk/ do
      assert_select ".product-stock:not(.is-out-of-stock)", "skladem"
    end
  end
end
