# Texts with a German version in a *_de column: title_i18n shows title_de on
# the German site, or the Czech title when there is no German one.
#
# When a record is saved with a Czech text but an empty German one, the German
# is filled in by DeepL (DeeplTranslator), so Austrian visitors don't get
# Czech. A German text the admin typed or corrected is never overwritten.
module Translatable
  extend ActiveSupport::Concern

  included do
    class_attribute :translated_attributes, default: []
    before_save :fill_missing_translations
  end

  class_methods do
    def translates(*attrs)
      self.translated_attributes += attrs.map(&:to_s)

      attrs.each do |attr|
        define_method("#{attr}_i18n") do
          if I18n.locale == :de
            de_value = read_attribute("#{attr}_de")
            de_value.presence || read_attribute(attr)
          else
            read_attribute(attr)
          end
        end
      end
    end
  end

  private

  def fill_missing_translations
    return unless DeeplTranslator.available?

    missing = translated_attributes.select do |attr|
      has_attribute?("#{attr}_de") && read_attribute(attr).present? && read_attribute("#{attr}_de").blank?
    end
    return if missing.empty?

    translations = DeeplTranslator.translate(missing.map { |attr| read_attribute(attr) })
    missing.zip(translations).each { |attr, german| write_attribute("#{attr}_de", german) } if translations
  end
end
