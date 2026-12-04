# Texts with a German version in a *_de column: title_i18n shows title_de on
# the German site, or the Czech title when there is no German one.
#
# The admin only edits Czech. When a record is saved, DeepL (DeeplTranslator)
# translates every Czech text that changed or has no German yet, so the
# Austrian site follows the Czech one. A German text set in the same save
# (the seeds) is kept. If DeepL is unavailable, the old German text stays.
module Translatable
  extend ActiveSupport::Concern

  included do
    class_attribute :translated_attributes, default: []
    before_save :translate_to_german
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

  # Czech texts whose German is missing or out of date.
  def untranslated_attributes
    translated_attributes.select do |attr|
      german = "#{attr}_de"
      next false unless has_attribute?(german) && !will_save_change_to_attribute?(german)

      if read_attribute(attr).blank?
        read_attribute(german).present? && will_save_change_to_attribute?(attr)
      else
        read_attribute(german).blank? || will_save_change_to_attribute?(attr)
      end
    end
  end

  private

  def translate_to_german
    attrs = untranslated_attributes
    return if attrs.empty?

    # A Czech text that was emptied empties the German one too.
    attrs.select { |attr| read_attribute(attr).blank? }.each { |attr| write_attribute("#{attr}_de", nil) }
    to_translate = attrs.select { |attr| read_attribute(attr).present? }
    return if to_translate.empty? || !DeeplTranslator.available?

    translations = DeeplTranslator.translate(to_translate.map { |attr| read_attribute(attr) })
    to_translate.zip(translations).each { |attr, german| write_attribute("#{attr}_de", german) } if translations
  end
end
