# Keeps spam bots out of public forms (the inquiry form, registration).
# The form carries two hidden fields (BotTrapHelper#bot_trap_fields):
#
# - a honeypot text field that people never see or fill in, but form-filling
#   bots do,
# - a signed timestamp of when the form was shown: a post without it was not
#   sent from our page, and one sent within a few seconds was not typed by a
#   person.
#
# A caught bot gets the normal success page, so it learns nothing, but nothing
# is saved and no e-mail goes out.
module BotTrap
  extend ActiveSupport::Concern

  HONEYPOT_FIELD = :kontrolni_pole
  TOKEN_FIELD = :form_token
  MIN_FILL_TIME = 3.seconds

  def self.verifier
    Rails.application.message_verifier("bot_trap")
  end

  def self.token(now = Time.current)
    verifier.generate(now.to_i)
  end

  private

  def bot_submission?
    reason =
      if params[HONEYPOT_FIELD].present? then "honeypot filled"
      elsif (shown_at = BotTrap.verifier.verified(params[TOKEN_FIELD].to_s)).nil? then "missing or forged form token"
      elsif Time.current.to_i - shown_at.to_i < MIN_FILL_TIME then "sent too fast"
      end
    Rails.logger.warn("[BotTrap] #{controller_name}##{action_name} rejected from #{request.remote_ip}: #{reason}") if reason
    reason.present?
  end
end
