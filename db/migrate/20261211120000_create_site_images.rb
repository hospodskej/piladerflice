# Photos built into the pages (home page tiles, sortiment and service photos,
# the contact photo...) can be replaced in Admin > Obrázky na webu. A row
# holds the uploaded replacement for one built-in picture, keyed by its path.
class CreateSiteImages < ActiveRecord::Migration[8.1]
  def change
    create_table :site_images do |t|
      t.string :key, null: false
      t.timestamps
    end
    add_index :site_images, :key, unique: true
  end
end
