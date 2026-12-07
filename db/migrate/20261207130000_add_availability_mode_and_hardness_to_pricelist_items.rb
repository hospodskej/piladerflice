# Admin > Ceník: availability can follow the e-shop or be set by hand on any
# row, and firewood rows say whether the wood is hard or soft. The hardness
# starts from the e-shop products of the same woods (Katalog > Tvrdost).
class AddAvailabilityModeAndHardnessToPricelistItems < ActiveRecord::Migration[8.1]
  class Item < ActiveRecord::Base
    self.table_name = "pricelist_items"
  end

  class Product < ActiveRecord::Base
    self.table_name = "catalog_products"
  end

  def up
    add_column :pricelist_items, :follow_eshop, :boolean, default: true, null: false
    add_column :pricelist_items, :hardness, :string

    Item.reset_column_information
    hardness_by_wood = Product.where(category: "palivove").where.not(hardness: nil)
                              .to_h { |product| [PricelistEshopStock.normalize(product.title), product.hardness] }
    Item.where(category: %w[palivove_volne palivove_skladane]).find_each do |item|
      woods = item.subcategory.to_s.split("/").map { |name| PricelistEshopStock.normalize(name) }
      found = woods.filter_map { |wood| hardness_by_wood[wood] }.uniq
      found = ["hard"] if found.empty? && woods.any? { |wood| wood.include?("tvrd") } # "Ostatní tvrdé"
      item.update_columns(hardness: found.first) if found.size == 1
    end
  end

  def down
    remove_column :pricelist_items, :hardness
    remove_column :pricelist_items, :follow_eshop
  end
end
