class InquiryMailer < ApplicationMailer
  NOTIFICATION_RECIPIENT = ENV.fetch("INQUIRY_NOTIFICATION_EMAIL", ENV.fetch("ORDER_NOTIFICATION_EMAIL", "pavelpatockaa@gmail.com"))

  def new_inquiry(inquiry)
    @inquiry = inquiry
    mail(
      to: NOTIFICATION_RECIPIENT,
      subject: "Nová poptávka ##{inquiry.id} – #{inquiry.full_name}"
    )
  end

  # "We have your inquiry" to the customer, in the form's language, with
  # what they asked for; the reply with prices comes from the shop by hand.
  def customer_confirmation(inquiry)
    @inquiry = inquiry
    I18n.with_locale(inquiry.locale.presence_in(%w[cs de]) || "cs") do
      mail(to: inquiry.email, subject: t("inquiry_mailer.subject", id: inquiry.id))
    end
  end
end
