# The admin no longer has German fields: German texts come from DeepL when a
# record is saved (Translatable). This fills the German texts that are still
# empty, once, on the deploy that has the DeepL key. Without the key or if
# DeepL fails, nothing changes and the German site shows Czech as before.
class FillMissingGermanTranslations < ActiveRecord::Migration[8.1]
  MODELS = %w[CatalogProduct CatalogVariant PricelistItem InquiryFormOption FaqItem FaqCategory FaqQuestion Promo Product Service].freeze

  def up
    return unless DeeplTranslator.available?

    MODELS.each do |name|
      name.constantize.find_each do |record|
        record.save!(validate: false, touch: false) if record.untranslated_attributes.any?
      rescue StandardError => e
        say "#{name} ##{record.id}: #{e.message}"
      end
    end
  end

  def down
  end
end
