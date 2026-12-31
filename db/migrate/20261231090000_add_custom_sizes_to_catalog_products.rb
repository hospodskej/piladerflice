# "Vlastní" in the home page's quick order: lumber cut to the customer's
# width, height and length, priced from the ceník. Per product, whether it's
# offered and in what range (mm); a blank limit means the range of the
# product's variants (CatalogProduct#custom_range).
class AddCustomSizesToCatalogProducts < ActiveRecord::Migration[8.1]
  def change
    change_table :catalog_products, bulk: true do |t|
      t.boolean :custom_sizes, default: true, null: false
      t.integer :custom_width_min_mm
      t.integer :custom_width_max_mm
      t.integer :custom_height_min_mm
      t.integer :custom_height_max_mm
      t.integer :custom_length_min_mm
      t.integer :custom_length_max_mm
    end
  end
end
