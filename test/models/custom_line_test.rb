require "test_helper"

class CustomLineTest < ActiveSupport::TestCase
  setup do
    @tramy = catalog_products(:tramy)
    # With the fixture's 100×100 mm, 3 m: 100 mm wide, 100–160 mm high, 3–5 m long.
    @tall = @tramy.catalog_variants.create!(key: "100-160-5000", width_mm: 100, height_mm: 160, length_label: "5 000 mm", in_stock: true, position: 1)
    @smrk = catalog_products(:smrk)
    PricelistItem.create!(category: "palivove_volne", subcategory: "Smrk", item_name: "1m", price: "1 300 Kč", price_de: "50 €")
    @smrk.catalog_variants.create!(key: "kontejner-100cm-5prm", variant_group: "kontejner", length_label: "100 cm", amount_value: 5, in_stock: true, position: 3)
  end

  def tramy(fields)
    CustomLine.from({ product_id: @tramy.id }.merge(fields))
  end

  def smrk(amount, length: "100 cm")
    CustomLine.from(product_id: @smrk.id, variant_group: "kontejner", length_label: length, amount: amount.to_s)
  end

  test "lumber cut to the customer's size is priced from the ceník per m³, with the VAT on top" do
    line = tramy(width_mm: "100", height_mm: "120", length_mm: "4500")

    assert line.valid?
    # 0.1 × 0.12 × 4.5 m = 0.054 m³ × 9 800 Kč = 529.20 → 529 Kč, + 21 % VAT = 640.09 → 640 Kč
    assert_equal 640, line.price.czk
    assert_not line.price.exact_eur?
    assert_nil line.standard_variant
    assert_equal "custom-tramy-100x120x4500", line.key
    assert_equal({ "product_id" => @tramy.id, "width_mm" => 100, "height_mm" => 120, "length_mm" => 4500 }, line.to_h)
    assert_equal({ "type" => "key", "value" => "common.custom_size" }, line.specs.first)
    assert_includes line.specs, { "type" => "raw", "value" => "4 500 mm" }
    assert_includes line.specs, { "type" => "raw", "value" => "100×120 mm" }
  end

  test "lumber outside its sizes, with a size missing or not a whole number, is no line" do
    assert_not tramy(width_mm: "120", height_mm: "120", length_mm: "4500").valid?, "the variants are 100 mm wide only"
    assert_not tramy(width_mm: "100", height_mm: "170", length_mm: "4500").valid?
    assert_not tramy(width_mm: "100", height_mm: "120", length_mm: "2999").valid?
    assert_not tramy(width_mm: "100", height_mm: "120").valid?
    assert_not tramy(width_mm: "100", height_mm: "12.5", length_mm: "4500").valid?
    assert_not tramy(width_mm: "100", height_mm: "-120", length_mm: "4500").valid?
  end

  test "the admin's limits widen or narrow the sizes, and the offer can be switched off" do
    @tramy.update!(custom_width_min_mm: 80, custom_width_max_mm: 200)
    assert tramy(width_mm: "150", height_mm: "120", length_mm: "4500").valid?

    @tramy.update!(custom_length_max_mm: 4000)
    assert_not tramy(width_mm: "100", height_mm: "120", length_mm: "4500").valid?
    assert tramy(width_mm: "100", height_mm: "120", length_mm: "5000").valid?, "a length the variants have is fine anyway"

    @tramy.update!(custom_sizes: false)
    assert_not tramy(width_mm: "100", height_mm: "120", length_mm: "4000").valid?
  end

  test "lumber without a ceník price is not offered in the customer's size" do
    pricelist_items(:tramy).destroy

    assert_not tramy(width_mm: "100", height_mm: "120", length_mm: "4500").valid?
  end

  test "the cut of a variant in stock is that variant" do
    assert_equal @tall, tramy(width_mm: "100", height_mm: "160", length_mm: "5000").standard_variant
  end

  test "a product that is not active is no line" do
    @tramy.update!(active: false)

    assert_nil tramy(width_mm: "100", height_mm: "120", length_mm: "4500")
    assert_nil CustomLine.from(product_id: 0)
  end

  test "firewood in a container of the customer's own size, from the smallest to the largest, at the ceník's price per PRM" do
    line = smrk(8)

    assert line.valid?
    assert_equal 10_400, line.price.czk, "8 PRM × 1 300 Kč, VAT included"
    assert_equal BigDecimal("400"), line.price.eur
    assert line.price.exact_eur?
    assert_equal "custom-smrk-kontejner-100-8", line.key
    assert_includes line.specs, { "type" => "amount", "value" => 8, "unit_key" => "common.per_m3" }

    assert_not smrk(4).valid?
    assert_not smrk(16).valid?
    assert_equal catalog_variants(:smrk_kontejner_100cm), smrk(15).standard_variant
  end

  test "firewood with one size in stock, or without a ceník price, has no own size" do
    assert_not CustomLine.from(product_id: @smrk.id, variant_group: "bedny", length_label: "50 cm", amount: "3").valid?

    PricelistItem.where(subcategory: "Smrk").destroy_all
    assert_not smrk(8).valid?
  end
end
