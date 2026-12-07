# E-shop firewood and lumber prices now follow the ceník (PricelistPrice):
# work them out once for the variants that already exist.
class SyncEshopPricesWithPricelist < ActiveRecord::Migration[8.1]
  def up
    PricelistPrice.sync!
  end

  def down
  end
end
