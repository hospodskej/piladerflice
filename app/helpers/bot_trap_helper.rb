module BotTrapHelper
  # Hidden fields for BotTrap: put inside every public form it guards.
  def bot_trap_fields
    safe_join([
      tag.div(class: "bot-trap", aria: { hidden: true }) do
        label_tag(BotTrap::HONEYPOT_FIELD, "Nevyplňujte") +
          text_field_tag(BotTrap::HONEYPOT_FIELD, nil, tabindex: -1, autocomplete: "off")
      end,
      hidden_field_tag(BotTrap::TOKEN_FIELD, BotTrap.token, id: nil)
    ])
  end
end
