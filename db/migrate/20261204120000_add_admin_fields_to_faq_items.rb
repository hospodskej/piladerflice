# The "Co by Vás mohlo zajímat?" carousel becomes editable in the admin:
# slides get an order and an uploaded background photo (has_one_attached
# :image). The old asset path stays as image_path, the picture of slides
# nobody has replaced yet. Line breaks are typed as Enter in the admin, so
# the stored <br> become newlines.
class AddAdminFieldsToFaqItems < ActiveRecord::Migration[8.1]
  class FaqItem < ActiveRecord::Base
    self.table_name = "faq_items"
  end

  def up
    rename_column :faq_items, :image, :image_path
    add_column :faq_items, :position, :integer, default: 0, null: false

    FaqItem.reset_column_information
    FaqItem.order(:id).each_with_index do |item, index|
      item.update_columns(
        position: index,
        content: item.content&.gsub(/<br\s*\/?>/i, "\n"),
        content_de: item.content_de&.gsub(/<br\s*\/?>/i, "\n")
      )
    end
  end

  def down
    FaqItem.find_each do |item|
      item.update_columns(content: item.content&.gsub("\n", "<br>"), content_de: item.content_de&.gsub("\n", "<br>"))
    end
    remove_column :faq_items, :position
    rename_column :faq_items, :image_path, :image
  end
end
