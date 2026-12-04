require "test_helper"

# German texts are translated by DeepL on save; the admin edits only Czech.
class Admin::NoGermanFieldsTest < ActionDispatch::IntegrationTest
  setup do
    post session_path, params: { email_address: "admin@piladerflice.cz", password: "correct-horse-battery" }
  end

  test "admin forms have no German text fields" do
    pages = [new_admin_faq_item_path, new_admin_faq_question_path, new_admin_faq_category_path, new_admin_promo_path,
             new_admin_catalog_product_path, admin_inquiry_form_options_path, admin_pricelist_items_path,
             edit_admin_catalog_product_path(CatalogProduct.first),
             new_admin_catalog_product_catalog_variant_path(CatalogProduct.first)]
    pages.each do |page|
      get page
      assert_response :success
      german = css_select("input[name$='_de]'], textarea[name$='_de]']").map { |field| field["name"] }
      assert_empty german - ["pricelist_item[price_de]"], "#{page} still has German fields"
    end
  end
end
