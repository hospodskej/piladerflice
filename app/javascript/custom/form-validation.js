// The browser writes the bubbles of required fields ("Please fill out this
// field.") in the language of the browser, not of the page. This replaces
// them with Czech or German texts, by <html lang>, for every form on the site.
const MESSAGES = {
  cs: {
    required: "Vyplňte prosím toto pole.",
    requiredCheckbox: "Zaškrtněte prosím toto políčko.",
    requiredSelect: "Vyberte prosím jednu z možností.",
    email: "Zadejte prosím platnou e-mailovou adresu.",
    url: "Zadejte prosím platnou adresu (URL).",
    tooShort: (min) => `Zadejte prosím alespoň ${min} znaků.`,
    tooLong: (max) => `Zadejte prosím nejvýše ${max} znaků.`,
    min: (min) => `Hodnota musí být alespoň ${min}.`,
    max: (max) => `Hodnota může být nejvýše ${max}.`,
    number: "Zadejte prosím číslo.",
    step: "Zadejte prosím platnou hodnotu.",
    pattern: "Zadejte prosím hodnotu v požadovaném tvaru."
  },
  de: {
    required: "Bitte füllen Sie dieses Feld aus.",
    requiredCheckbox: "Bitte aktivieren Sie dieses Kästchen.",
    requiredSelect: "Bitte wählen Sie eine Option aus.",
    email: "Bitte geben Sie eine gültige E-Mail-Adresse ein.",
    url: "Bitte geben Sie eine gültige Adresse (URL) ein.",
    tooShort: (min) => `Bitte geben Sie mindestens ${min} Zeichen ein.`,
    tooLong: (max) => `Bitte geben Sie höchstens ${max} Zeichen ein.`,
    min: (min) => `Der Wert muss mindestens ${min} sein.`,
    max: (max) => `Der Wert darf höchstens ${max} sein.`,
    number: "Bitte geben Sie eine Zahl ein.",
    step: "Bitte geben Sie einen gültigen Wert ein.",
    pattern: "Bitte geben Sie den Wert im verlangten Format ein."
  }
}

function messageFor(field) {
  const t = MESSAGES[document.documentElement.lang] || MESSAGES.cs
  const v = field.validity

  if (v.valueMissing) {
    if (field.type === "checkbox" || field.type === "radio") return t.requiredCheckbox
    if (field.tagName === "SELECT") return t.requiredSelect
    return t.required
  }
  if (v.typeMismatch) return field.type === "email" ? t.email : t.url
  if (v.badInput) return t.number
  if (v.tooShort) return t.tooShort(field.minLength)
  if (v.tooLong) return t.tooLong(field.maxLength)
  if (v.rangeUnderflow) return t.min(field.min)
  if (v.rangeOverflow) return t.max(field.max)
  if (v.stepMismatch) return t.step
  if (v.patternMismatch) return field.title || t.pattern
  return ""
}

// "invalid" doesn't bubble, so listen while it travels down (capture).
document.addEventListener("invalid", (event) => {
  const field = event.target
  if (!(field instanceof HTMLInputElement || field instanceof HTMLTextAreaElement || field instanceof HTMLSelectElement)) return

  field.setCustomValidity("") // re-check against the field's own rules first
  if (!field.validity.valid) field.setCustomValidity(messageFor(field))
}, true)

// A custom message keeps the field invalid until it is cleared, so clear it
// as soon as the visitor changes the field.
const clear = (event) => {
  const field = event.target
  if (field && typeof field.setCustomValidity === "function") field.setCustomValidity("")
}
document.addEventListener("input", clear, true)
document.addEventListener("change", clear, true)
