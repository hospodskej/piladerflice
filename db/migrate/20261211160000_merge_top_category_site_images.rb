# The home page's Palivové dřevo and Stavební dřevo tiles now show the
# Sortiment tiles' photos (like Výrobní zbytky before), so Admin > Obrázky na
# webu has one picture for each. A photo uploaded for a home tile becomes that
# one; when both were uploaded, the newer upload wins.
class MergeTopCategorySiteImages < ActiveRecord::Migration[8.1]
  class SiteImageRow < ActiveRecord::Base
    self.table_name = "site_images"
  end

  MERGES = {
    "top-kategorie/top-palivove-drevo.webp" => "sortiment/palivove-drevo.webp",
    "top-kategorie/top-stavebni-drevo.webp" => "sortiment/stavebni-rezivo.webp"
  }.freeze

  def up
    MERGES.each do |old_key, new_key|
      old = SiteImageRow.find_by(key: old_key)
      next unless old

      current = SiteImageRow.find_by(key: new_key)
      if current.nil? || old.updated_at > current.updated_at
        remove(current) if current
        old.update_columns(key: new_key, updated_at: Time.current)
      else
        remove(old)
      end
    end
  end

  def down
  end

  private

  def remove(row)
    ActiveStorage::Attachment.where(record_type: "SiteImage", record_id: row.id).find_each(&:purge)
    row.delete
  end
end
