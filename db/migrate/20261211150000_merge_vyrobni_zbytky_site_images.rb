# The home page's "Výrobní zbytky" tile now shows the Sortiment tile's photo,
# so Admin > Obrázky na webu has one picture for both. A photo uploaded for
# the home tile becomes that one (the newer upload wins when both exist).
class MergeVyrobniZbytkySiteImages < ActiveRecord::Migration[8.1]
  class SiteImageRow < ActiveRecord::Base
    self.table_name = "site_images"
  end

  OLD = "top-kategorie/top-vyrobni-zbytky.webp".freeze
  NEW = "sortiment/vyrobni-zbytky.webp".freeze

  def up
    old = SiteImageRow.find_by(key: OLD)
    return unless old

    current = SiteImageRow.find_by(key: NEW)
    if current.nil? || old.updated_at > current.updated_at
      if current
        ActiveStorage::Attachment.where(record_type: "SiteImage", record_id: current.id).find_each(&:purge)
        current.delete
      end
      old.update_columns(key: NEW, updated_at: Time.current)
    else
      ActiveStorage::Attachment.where(record_type: "SiteImage", record_id: old.id).find_each(&:purge)
      old.delete
    end
  end

  def down
  end
end
