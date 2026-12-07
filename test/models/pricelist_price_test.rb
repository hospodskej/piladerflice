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
end
