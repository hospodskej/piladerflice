module Admin
  # Admin > Obrázky na webu: replace a picture built into the pages, or go
  # back to the original.
  class SiteImagesController < BaseController
    def index
      @replacements = SiteImage.with_attached_image.index_by(&:key)
    end

    def update
      key = params[:key].to_s
      return redirect_to(admin_site_images_path, alert: "Neznámý obrázek.") unless SiteImage::KEYS.include?(key)

      upload = params.dig(:site_image, :image)
      return redirect_to(admin_site_images_path(anchor: anchor(key)), alert: "Vyberte prosím obrázek.") if upload.blank?

      site_image = SiteImage.find_or_initialize_by(key: key)
      site_image.image = upload
      if site_image.save
        redirect_to admin_site_images_path(anchor: anchor(key)), notice: "Obrázek „#{SiteImage.label_for(key)}“ byl vyměněn."
      else
        redirect_to admin_site_images_path(anchor: anchor(key)), alert: site_image.errors.full_messages.to_sentence
      end
    end

    def destroy
      key = params[:key].to_s
      SiteImage.find_by(key: key)&.destroy
      redirect_to admin_site_images_path(anchor: anchor(key)), notice: "Obrázek „#{SiteImage.label_for(key)}“ je zase původní."
    end

    private

    def anchor(key)
      "img-#{key.parameterize}"
    end
  end
end
