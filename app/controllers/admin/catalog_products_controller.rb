module Admin
  class CatalogProductsController < BaseController
    before_action :set_catalog_product, only: [:edit, :update, :destroy, :stock, :variant_images, :reset_variant_images]

    def index
      @catalog_products = CatalogProduct.ordered.with_starting_price
    end

    def new
      @catalog_product = CatalogProduct.new
    end

    def create
      @catalog_product = CatalogProduct.new(catalog_product_params)

      if @catalog_product.save
        redirect_to edit_admin_catalog_product_path(@catalog_product), notice: "Produkt byl vytvořen. Nyní k němu přidejte varianty s cenami."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @catalog_product.update(catalog_product_params)
        redirect_to edit_admin_catalog_product_path(@catalog_product), notice: "Produkt byl uložen."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    # "Vše skladem" / "Nic skladem": every variant at once.
    def stock
      in_stock = ActiveModel::Type::Boolean.new.cast(params[:in_stock])
      @catalog_product.catalog_variants.update_all(in_stock: in_stock, updated_at: Time.current)
      redirect_to edit_admin_catalog_product_path(@catalog_product),
                  notice: in_stock ? "Všechny varianty jsou skladem." : "Žádná varianta není skladem; produkt se v e-shopu i Ceníku ukáže jako nedostupný."
    end

    # One photo for every variant of a group (all containers, all crates), so
    # the photo doesn't have to be uploaded variant by variant. Each variant
    # gets its own copy, so changing or removing one leaves the others alone.
    def variant_images
      file = params.require(:image)
      variants = variants_in_group
      variants.each do |variant|
        file.rewind
        variant.image.attach(io: file.tempfile, filename: file.original_filename, content_type: file.content_type)
      end
      redirect_to edit_admin_catalog_product_path(@catalog_product, anchor: "variant-images"),
                  notice: "Fotka je nastavená u #{variants.size} variant."
    end

    # Removes the variants' own photos in a group: they show the shared
    # default photo again.
    def reset_variant_images
      variants_in_group.each { |variant| variant.image.purge if variant.image.attached? }
      redirect_to edit_admin_catalog_product_path(@catalog_product, anchor: "variant-images"),
                  notice: "Varianty ukazují zase výchozí fotku."
    end

    def destroy
      @catalog_product.destroy
      redirect_to admin_catalog_products_path, notice: "Produkt byl smazán."
    end

    private

    def variants_in_group
      group = params[:group].presence
      @catalog_product.catalog_variants.with_attached_image.select { |variant| variant.variant_group == group }
    end

    def set_catalog_product
      @catalog_product = CatalogProduct.find(params[:id])
    end

    def catalog_product_params
      params.require(:catalog_product).permit(
        :key, :template, :category, :hardness, :image, :active, :position,
        :title, :type_label, :subtitle, :description, :drying_note, :image_alt,
        :custom_sizes, *CatalogProduct::CUSTOM_DIMENSIONS.flat_map { |dimension| [:"custom_#{dimension}_min_mm", :"custom_#{dimension}_max_mm"] }
      )
    end
  end
end
