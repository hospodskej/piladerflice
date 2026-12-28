class CartItemsController < ApplicationController
  QUICK_ORDER_MAX_LINES = 20
  QUICK_ORDER_MAX_QUANTITY = 100

  def create
    variant = CatalogVariant.joins(:catalog_product).where(catalog_products: { active: true }).find(params.require(:catalog_variant_id))

    @added_line_id = current_cart.add(variant, params[:quantity])
    @added_item = current_cart.find(@added_line_id)

    respond_to do |format|
      format.turbo_stream
      format.html { redirect_back fallback_location: root_path }
    end
  end

  # The "Rychlá objednávka" on the home page: several variants at once, then
  # the cart, where the customer fills in the rest. Unknown, inactive or
  # out-of-stock variants are skipped.
  def quick
    lines = Array(params[:items]).filter_map do |item|
      item = item.respond_to?(:permit) ? item.permit(:catalog_variant_id, :quantity) : next
      quantity = item[:quantity].to_i
      next if quantity < 1
      [item[:catalog_variant_id], [quantity, QUICK_ORDER_MAX_QUANTITY].min]
    end.first(QUICK_ORDER_MAX_LINES)

    variants = CatalogVariant.joins(:catalog_product).where(catalog_products: { active: true }, in_stock: true)
                             .includes(:catalog_product).where(id: lines.map(&:first)).index_by { |variant| variant.id.to_s }
    added = lines.count do |id, quantity|
      variant = variants[id.to_s]
      current_cart.add(variant, quantity) if variant
    end

    if added.positive?
      redirect_to cart_path, notice: t("home.quick_order.added", count: added)
    else
      redirect_back fallback_location: root_path, alert: t("home.quick_order.nothing_added")
    end
  end

  def update
    current_cart.update_quantity(params[:id], params.require(:quantity))
    respond_to do |format|
      format.turbo_stream
      format.html { redirect_to cart_path }
    end
  end

  def destroy
    current_cart.remove(params[:id])
    respond_to do |format|
      format.turbo_stream { render :update }
      format.html { redirect_to cart_path }
    end
  end
end
