class CheckoutController < ApplicationController
  include BotTrap

  # Every order sends two e-mails.
  rate_limit to: 5, within: 10.minutes, only: :confirm, with: -> { too_many_attempts }

  PROFILE_ATTRIBUTES = User::PROFILE_ATTRIBUTES

  before_action :no_store
  before_action :redirect_if_cart_empty, except: [:confirmation]
  before_action :redirect_unless_shipping_selected, only: [:details, :update_details, :summary, :confirm]
  before_action :redirect_unless_details_complete, only: [:summary, :confirm]

  def shipping
  end

  def update_shipping
    current_checkout.update(shipping_params)
    redirect_to checkout_details_path
  end

  def details
    prefill_from_account if current_user
    prefill_from_delivery_estimate
  end

  def update_details
    current_checkout.update(details_params)
    if details_params.values.any? { |value| RejectsLinks.link?(value) }
      redirect_to checkout_details_path, alert: t("security.links_not_allowed")
    else
      redirect_to checkout_summary_path
    end
  end

  def summary
    @order = Order.new(order_attributes)
    @delivery = delivery_quote
  end

  def confirm
    # The summary is filled in already, so a person can confirm it quickly;
    # a bot posting straight here has no form token.
    return redirect_to(root_path) if bot_submission?(min_fill_time: 0)

    @order = Order.new(order_attributes)
    @delivery = delivery_quote

    if params[:terms_agreement] != "1"
      @order.errors.add(:base, t("checkout.terms_required"))
      render :summary, status: :unprocessable_entity
      return
    end

    if save_order
      save_to_account if current_user
      deliver_order_notification(@order)
      deliver_customer_confirmation(@order)
      current_cart.clear
      current_checkout.clear
      session[:last_order_id] = @order.id
      redirect_to checkout_confirmation_path
    else
      render :summary, status: :unprocessable_entity
    end
  end

  def confirmation
    @order = Order.find_by(id: session[:last_order_id])

    unless @order
      redirect_to cart_path
      return
    end
  end

  private

  def redirect_if_cart_empty
    redirect_to cart_path if current_cart.empty?
  end

  def redirect_unless_shipping_selected
    redirect_to checkout_shipping_path unless current_checkout.shipping_selected?
  end

  def redirect_unless_details_complete
    redirect_to checkout_details_path unless current_checkout.details_complete?
  end

  def shipping_params
    params.permit(:shipping_method, :payment_method, :country)
  end

  def details_params
    params.permit(
      :first_name, :last_name, :email, :phone, :newsletter_opt_in,
      :billing_street, :billing_city, :billing_zip, :billing_country,
      :company_purchase, :company_name, :company_ico, :company_dic,
      :delivery_address_different, :delivery_street, :delivery_city, :delivery_zip, :delivery_country
    )
  end

  def order_attributes
    {
      user_id: current_user&.id,
      first_name: current_checkout["first_name"],
      last_name: current_checkout["last_name"],
      email: current_checkout["email"],
      phone: current_checkout["phone"],
      newsletter_opt_in: current_checkout.newsletter_opt_in?,
      billing_street: current_checkout["billing_street"],
      billing_city: current_checkout["billing_city"],
      billing_zip: current_checkout["billing_zip"],
      billing_country: current_checkout["billing_country"],
      company_purchase: current_checkout.company_purchase?,
      company_name: current_checkout["company_name"],
      company_ico: current_checkout["company_ico"],
      company_dic: current_checkout["company_dic"],
      delivery_address_different: current_checkout.delivery_address_different?,
      delivery_street: current_checkout["delivery_street"],
      delivery_city: current_checkout["delivery_city"],
      delivery_zip: current_checkout["delivery_zip"],
      delivery_country: current_checkout["delivery_country"],
      shipping_method: current_checkout["shipping_method"],
      payment_method: current_checkout["payment_method"],
      items_snapshot: cart_items_snapshot,
      subtotal_czk: current_cart.subtotal_czk,
      discount_code: current_cart.discount_applied? ? current_cart.discount.code : nil,
      discount_czk: current_cart.discount_applied? ? current_cart.discount_czk : nil,
      delivery_distance_km: delivery_quote&.round_trip_km,
      delivery_czk: delivery_quote&.price_czk,
      vat_czk: vat_breakdown.vat_czk,
      vat_breakdown: vat_breakdown.by_rate.transform_keys(&:to_s),
      vat_country: vat_breakdown.country,
      total_czk: total_czk,
      locale: I18n.locale.to_s,
      currency: eur_order? ? "EUR" : "CZK",
      eur_amounts: (eur_amounts if eur_order?)
    }
  end

  # Ordered on the Austrian site: the order is in € (the prices shown there).
  def eur_order?
    I18n.locale == :de
  end

  # The € amounts the customer sees, kept on the order.
  def eur_amounts
    eur = vat_breakdown_eur
    delivery = delivery_quote&.price
    {
      "subtotal" => decimal(current_cart.subtotal.eur),
      "discount" => (decimal(current_cart.discount_amount.eur) if current_cart.discount_applied?),
      "delivery" => (decimal(delivery.eur) if delivery),
      "vat" => decimal(eur.vat),
      "vat_breakdown" => eur.by_rate.to_h { |rate, amount| [rate.to_s, decimal(amount)] },
      "total" => decimal(eur.total)
    }
  end

  def vat_breakdown_eur
    current_cart.vat_breakdown_eur(country: current_vat_country, delivery_eur: delivery_quote&.price&.eur || 0)
  end

  def decimal(amount)
    format("%.2f", amount)
  end

  # Goods after the discount plus the approximate delivery price, both incl. VAT.
  def total_czk
    current_cart.total_czk + delivery_quote&.price_czk.to_i
  end

  def vat_breakdown
    @vat_breakdown ||= current_cart.vat_breakdown(country: current_vat_country, delivery_czk: delivery_quote&.price_czk.to_i)
  end

  # Saves the order and counts a use of its discount code, together. When
  # the code stopped applying since the customer saw the summary, nothing
  # is saved and the summary says why.
  def save_order
    if current_cart.discount && !current_cart.discount_applied?
      reason = helpers.discount_reason_message(current_cart.discount_unusable_reason, current_cart.discount)
      @order.errors.add(:base, t("cart.discount_not_applied", code: current_cart.discount.code, reason: reason))
      return false
    end

    Order.transaction do
      raise ActiveRecord::Rollback unless @order.save

      if current_cart.discount_applied? && !current_cart.discount.redeem!
        current_cart.discount.reload
        @order.errors.add(:base, t("cart.discount_not_applied", code: current_cart.discount.code, reason: t("cart.discount_errors.used_up")))
        raise ActiveRecord::Rollback
      end

      true
    end || false
  end

  def delivery_quote
    return @delivery_quote if defined?(@delivery_quote)

    @delivery_quote = DeliveryQuote.for_checkout(current_checkout)
  end

  def cart_items_snapshot
    current_cart.items.map do |item|
      {
        catalog_variant_id: (item.id unless item.custom),
        custom: item.custom,
        product_key: item.product_key,
        image: item.image,
        unit_price_czk: item.unit_price_czk,
        unit_price_eur: (format("%.2f", item.unit_price.eur) if eur_order?),
        category: item.category,
        specs: item.specs,
        quantity: item.quantity
      }
    end.to_json
  end

  def prefill_from_account
    return if current_checkout["first_name"].present?

    current_checkout.update(
      current_user.attributes.slice(*PROFILE_ATTRIBUTES).merge(
        email: current_user.email_address
      )
    )
  end

  # The town and PSČ the customer gave in "Kam vozíme?", unless they already
  # filled in an address.
  def prefill_from_delivery_estimate
    estimate = current_delivery_estimate
    return unless estimate && current_checkout["billing_city"].blank?

    current_checkout.update(billing_city: estimate.place, billing_zip: estimate.zip)
  end

  def save_to_account
    current_user.update(current_checkout.to_h.slice(*PROFILE_ATTRIBUTES))
  end

  def deliver_order_notification(order)
    I18n.with_locale(:cs) { OrderMailer.new_order(order).deliver_now }
  rescue StandardError => e
    Rails.logger.error("[OrderMailer] failed to send business notification for order ##{order.id}: #{e.class}: #{e.message}")
  end

  def deliver_customer_confirmation(order)
    I18n.with_locale(order.locale) { OrderMailer.customer_confirmation(order).deliver_now }
  rescue StandardError => e
    Rails.logger.error("[OrderMailer] failed to send customer confirmation for order ##{order.id}: #{e.class}: #{e.message}")
  end
end
