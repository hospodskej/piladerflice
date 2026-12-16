require "test_helper"

# The photo on the e-shop's variant cards: the shared container or crate
# photo by default (replaceable in Obrázky na webu), one photo for a whole
# group set from the product page, or a variant's own photo.
class VariantImagesTest < ActionDispatch::IntegrationTest
  setup do
    post session_path, params: { email_address: "admin@piladerflice.cz", password: "correct-horse-battery" }
    @smrk = catalog_products(:smrk)
    @containers = @smrk.catalog_variants.where(variant_group: "kontejner")
    @crate = catalog_variants(:smrk_bedny)
  end

  test "one photo for all containers of a product, and back to the default" do
    patch variant_images_admin_catalog_product_path(@smrk), params: { group: "kontejner", image: fixture_file_upload("sample.png", "image/png") }
    assert_redirected_to edit_admin_catalog_product_path(@smrk, anchor: "variant-images")

    assert @containers.reload.all? { |variant| variant.image.attached? }
    assert_equal @containers.size, @containers.map { |variant| variant.image.blob_id }.uniq.size, "each variant has its own copy"
    assert_not @crate.reload.image.attached?, "the crates are left alone"

    get "/eshop/smrk"
    assert_select "img.inventory-img[src*='/rails/active_storage/']", minimum: 1

    delete variant_images_admin_catalog_product_path(@smrk, group: "kontejner")
    assert @containers.reload.none? { |variant| variant.image.attached? }
  end

  test "the default container photo can be replaced in Obrázky na webu" do
    patch admin_site_image_path(key: "eshop/container.webp"), params: { site_image: { image: fixture_file_upload("sample.png", "image/png") } }

    get "/eshop/smrk"
    assert_select "img.inventory-img[alt=?][src*='/rails/active_storage/']", I18n.t("common.container")
  end

  test "a variant's own photo can be removed" do
    variant = @containers.first
    variant.image.attach(fixture_file_upload("sample.png", "image/png"))

    patch admin_catalog_product_catalog_variant_path(@smrk, variant), params: { catalog_variant: { remove_image: "1" } }
    assert_not variant.reload.image.attached?
  end

  test "the admin shows which photo a variant without its own has" do
    get edit_admin_catalog_product_path(@smrk)
    assert_select ".admin-thumb-note", text: "výchozí"
    assert_select "#variant-images"
    assert_select ".admin-site-image strong", text: "Kontejnery (#{@containers.size})"
  end
end
