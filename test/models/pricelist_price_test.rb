require "test_helper"

class PricelistPriceTest < ActiveSupport::TestCase
  test "reads a single price from a ceník cell" do
    assert_equal 9800, PricelistPrice.amount("9 800 Kč / m<sup>3</sup>")
    assert_equal BigDecimal("97.3"), PricelistPrice.amount("97,30 €")
    assert_equal 67, PricelistPrice.amount("67 €")
    assert_nil PricelistPrice.amount("---")
    assert_nil PricelistPrice.amount("Po domluvě")
    assert_nil PricelistPrice.amount("1 000 Kč – 1 400 Kč")
  end

  test "reads lengths in millimetres" do
    assert_equal 3000, PricelistPrice.length_mm("3 000 mm")
    assert_equal 4000, PricelistPrice.length_mm("4m")
    assert_equal 330, PricelistPrice.length_mm("33 cm")
  end

  test "lumber: width × height × length × price per m³" do
    variant = catalog_variants(:tramy_variant)
    variant.assign_attributes(width_mm: 100, height_mm: 120, length_label: "4 000 mm")
    result = PricelistPrice.new.for(variant)
    assert_equal 470, result.czk # 0,048 m³ × 9 800 Kč
    assert_nil result.eur
    assert_equal pricelist_items(:tramy), result.item
  end

  test "firewood: PRM × price per PRM of that wood, length and kind, in Kč and €" do
    product = CatalogProduct.create!(key: "jasan-test", title: "Jasan", template: "firewood", category: "palivove")
    variant = product.catalog_variants.create!(key: "k-100-5", variant_group: "kontejner", length_label: "100 cm", amount_value: 5, price_czk: 1)
    assert_equal 8700, variant.price_czk    # 5 × 1 740 Kč
    assert_equal BigDecimal("335"), variant.price_eur # 5 × 67 €

    crate = product.catalog_variants.create!(key: "b-100", variant_group: "bedny", length_label: "100 cm", amount_value: 1, price_czk: 1234)
    assert_equal 1234, crate.price_czk, "no skládané row: the price stays as typed"
  end

  test "changing the ceník reprices the e-shop" do
    variant = catalog_variants(:tramy_variant)
    variant.update!(width_mm: 100, height_mm: 100, length_label: "4 000 mm")
    assert_equal 392, variant.price_czk

    pricelist_items(:tramy).update!(price: "10 000 Kč / m<sup>3</sup>")
    assert_equal 400, variant.reload.price_czk
  end

  test "a grade with its own ceník row uses it, other grades use the product's row" do
    product = CatalogProduct.create!(key: "prkna-test", title: "Prkna", template: "lumber", category: "rezivo")
    PricelistItem.create!(category: "stavebni", item_name: "Prkna (24mm)", price: "7 000 Kč / m<sup>3</sup>")
    PricelistItem.create!(category: "stavebni", item_name: "Prkna II. třída (24mm)", price: "5 000 Kč / m<sup>3</sup>")
    first = product.catalog_variants.create!(key: "i-4m", grade: "I. jakostní třída", width_mm: 100, height_mm: 24, length_label: "4 000 mm", price_czk: 1)
    second = product.catalog_variants.create!(key: "ii-4m", grade: "II. jakostní třída", width_mm: 100, height_mm: 24, length_label: "4 000 mm", price_czk: 1)

    assert_equal 67, first.price_czk  # 0,0096 m³ × 7 000 Kč
    assert_equal 48, second.price_czk # 0,0096 m³ × 5 000 Kč

    second.update!(in_stock: false)
    assert_equal false, PricelistEshopStock.new.available?(PricelistItem.new(category: "stavebni", item_name: "Prkna II. třída (24mm)", price: "1"))
    assert_equal true, PricelistEshopStock.new.available?(PricelistItem.new(category: "stavebni", item_name: "Prkna (24mm)", price: "1"))
    assert_nil PricelistEshopStock.row_grade("Prkna hoblovaná", "Prkna")
  end

  test "by-products: the ceník row of the same name, by hardness when it says so" do
    product = catalog_products(:odkory)
    dub = product.catalog_variants.create!(key: "dub", variant_label: "Dub", price_czk: 1)
    PricelistItem.create!(category: "zbytky", item_name: "Tvrdé dřevo - Odkory na topení", price: "2 000 Kč")
    PricelistItem.create!(category: "zbytky", item_name: "Měkké dřevo - Odkory na topení", price: "1 100 Kč")
    prices = PricelistPrice.new

    assert_equal 2000, prices.for(dub).czk
    assert_equal 1100, prices.for(catalog_variants(:odkory_smrk)).czk
    assert_nil prices.for(dub).eur
  end

  test "by-products: a row without hardness prices every wood, a range keeps the typed price" do
    variant = catalog_variants(:odkory_smrk)
    item = PricelistItem.create!(category: "zbytky", item_name: "Odkory na topení", price: "1 000 Kč – 1 400 Kč")
    assert_nil PricelistPrice.new.for(variant)

    item.update!(price: "1 200 Kč")
    assert_equal 1200, variant.reload.price_czk
  end
end
