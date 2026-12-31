require "test_helper"

class Admin::CatalogProductsControllerTest < ActionDispatch::IntegrationTest
  setup do
    post session_path, params: { email_address: "admin@piladerflice.cz", password: "correct-horse-battery" }
    @tramy = catalog_products(:tramy)
  end

  test "lumber has the limits of the quick order's own size, with the variants' sizes for blank ones" do
    get edit_admin_catalog_product_path(@tramy)

    assert_response :success
    assert_select "input[type=checkbox][name='catalog_product[custom_sizes]'][checked]"
    assert_select "input[name='catalog_product[custom_height_min_mm]'][placeholder='100']"
    assert_select "input[name='catalog_product[custom_length_max_mm]'][placeholder='3000']"

    get edit_admin_catalog_product_path(catalog_products(:smrk))
    assert_select "input[name='catalog_product[custom_sizes]']", count: 0, message: "firewood has none"
  end

  test "the limits are saved, and a range ending below its start is not" do
    patch admin_catalog_product_path(@tramy), params: { catalog_product: { custom_sizes: "0", custom_width_min_mm: "80", custom_width_max_mm: "200", custom_length_max_mm: "" } }
    @tramy.reload
    assert_not @tramy.custom_sizes?
    assert_equal [ 80, 200, nil ], [ @tramy.custom_width_min_mm, @tramy.custom_width_max_mm, @tramy.custom_length_max_mm ]

    patch admin_catalog_product_path(@tramy), params: { catalog_product: { custom_height_min_mm: "150", custom_height_max_mm: "120" } }
    assert_response :unprocessable_entity
    assert_select ".admin-flash-alert li", text: "Výška do musí být alespoň 150"
    assert_nil @tramy.reload.custom_height_min_mm
  end
end
