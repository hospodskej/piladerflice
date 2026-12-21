# By-products (štěpka, odkory, piliny) now take their price from the ceník,
# which lists them as final prices with VAT ("Štěpka 700 Kč" is what the
# customer pays), so their VAT rule switches to prices including VAT.
class ByproductsPricedFromPricelist < ActiveRecord::Migration[8.1]
  def up
    execute "UPDATE vat_rules SET prices_include_vat = 1 WHERE category = 'zbytky'"
    PricelistItem.reset_column_information
    CatalogVariant.reset_column_information
    PricelistPrice.sync!
  end

  def down
    execute "UPDATE vat_rules SET prices_include_vat = 0 WHERE category = 'zbytky'"
  end
end
