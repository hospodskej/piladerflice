# Ceník availability of rows sold in the e-shop is set only in Katalog
# ("Skladem") again, so the per-row "follow the e-shop" switch goes.
class RemoveFollowEshopFromPricelistItems < ActiveRecord::Migration[8.1]
  def change
    remove_column :pricelist_items, :follow_eshop, :boolean, default: true, null: false
  end
end
