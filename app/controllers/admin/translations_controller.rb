module Admin
  # The "Přeložit do němčiny" button in the admin forms: Czech texts in,
  # German out (DeeplTranslator).
  class TranslationsController < BaseController
    MAX_TEXTS = 30
    MAX_LENGTH = 5_000

    def create
      texts = Array(params[:texts]).first(MAX_TEXTS).map { |text| text.to_s.first(MAX_LENGTH) }
      translations = DeeplTranslator.translate(texts)

      if translations
        render json: { translations: translations }
      else
        message = DeeplTranslator.available? ? "Překlad se nepovedl, zkuste to prosím znovu." : "Překladač není nastavený (chybí DEEPL_API_KEY)."
        render json: { error: message }, status: :service_unavailable
      end
    end
  end
end
