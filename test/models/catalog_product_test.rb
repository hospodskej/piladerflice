require "test_helper"

class CatalogProductTest < ActiveSupport::TestCase
  test "title_i18n falls back to the Czech title when no German translation is set" do
    product = catalog_products(:odkory)
    product.update!(title_de: nil)

    I18n.with_locale(:de) { assert_equal product.title, product.title_i18n }
  end

  test "title_i18n uses the German title when present" do
    product = catalog_products(:smrk)
    I18n.with_locale(:de) { assert_equal "Fichte", product.title_i18n }
  end

  test "starting_price_czk is the cheapest in-stock price per PRM for firewood" do
    product = catalog_products(:smrk)
    # container: 1 500 Kč for 15 PRM = 100 Kč / PRM; crate: 900 Kč for 1 PRM
    assert_equal 100, product.starting_price_czk
    assert_equal 100, product.customer_starting_price.czk
    assert product.priced_per_unit?
  end

  test "starting_price_czk falls back to the cheapest variant when none are in stock" do
    product = catalog_products(:smrk)
    product.catalog_variants.update_all(in_stock: false)
    cheapest_overall = product.catalog_variants.min_by(&:unit_price_czk)

    assert_equal cheapest_overall.unit_price_czk.round, product.starting_price_czk
    assert_equal 87, product.starting_price_czk # 1 300 Kč / 15 PRM
  end

  test "other products start at their cheapest whole variant" do
    product = catalog_products(:odkory)
    assert_not product.priced_per_unit?
    assert_equal product.catalog_variants.select(&:in_stock?).map(&:price_czk).min, product.starting_price_czk
  end

  test "starting_price_czk is nil for a product with no variants" do
    product = catalog_products(:odkory)
    product.catalog_variants.destroy_all

    assert_nil product.starting_price_czk
  end

  test "with_starting_price loads the same prices with the products, in one query" do
    catalog_products(:smrk).catalog_variants.update_all(in_stock: false)
    catalog_products(:odkory).catalog_variants.destroy_all
    expected = CatalogProduct.all.to_h { |product| [product.key, product.starting_price_czk] }
    assert_includes expected.values, nil

    queries = 0
    counter = ->(*, payload) { queries += 1 unless payload[:name] == "SCHEMA" }
    loaded = ActiveSupport::Notifications.subscribed(counter, "sql.active_record") do
      CatalogProduct.with_starting_price.to_h { |product| [product.key, product.starting_price_czk] }
    end

    assert_equal expected, loaded
    assert_equal 1, queries
  end

  test "requires a unique key" do
    duplicate = CatalogProduct.new(catalog_products(:smrk).attributes.except("id"))
    assert_not duplicate.valid?
    assert duplicate.errors.of_kind?(:key, :taken)
  end

  test "requires template to be one of the known templates" do
    product = CatalogProduct.new(key: "test", template: "bogus", category: "palivove")
    assert_not product.valid?
    assert product.errors.of_kind?(:template, :inclusion)
  end

  test "hardness is optional but must be hard or soft when present" do
    product = catalog_products(:tramy)
    assert_nil product.hardness
    assert product.valid?

    product.hardness = "bogus"
    assert_not product.valid?
  end

  test "hardness normalizes a blank string (from the admin form's blank option) to nil" do
    product = catalog_products(:tramy)
    product.hardness = ""

    assert product.valid?
    assert_nil product.hardness
  end

  test "optimizes a PNG image attached through the admin upload form" do
    product = catalog_products(:tramy)
    source = Rails.root.join("test/fixtures/files/sample.png")
    original_size = File.size(source)

    tempfile = Tempfile.new([ "sample", ".png" ], binmode: true)
    tempfile.write(File.binread(source))
    tempfile.rewind
    upload = ActionDispatch::Http::UploadedFile.new(tempfile: tempfile, filename: "sample.png", type: "image/png")

    product.image = upload
    product.save!

    assert product.image.blob.byte_size < original_size
  ensure
    tempfile&.close!
  end
end
