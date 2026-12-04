import { Controller } from "@hotwired/stimulus"

// "Přeložit do němčiny" in the admin forms: sends every Czech field that has a
// German twin (an id ending in "_de") to DeepL through the server, and fills
// the German fields with the result. Nothing is saved until the form is.
export default class extends Controller {
  static values = { url: String }
  static targets = ["button", "status"]

  async translate(event) {
    event.preventDefault()
    const form = this.element.closest("form")
    const pairs = [...form.querySelectorAll("input[id$='_de'], textarea[id$='_de']")]
      .map(german => [form.querySelector(`#${german.id.slice(0, -3)}`), german])
      .filter(([czech]) => czech && czech.value.trim() !== "")
    if (pairs.length === 0) return this.show("Není co překládat: české texty jsou prázdné.")

    const filled = pairs.filter(([, german]) => german.value.trim() !== "")
    if (filled.length > 0 && !confirm("Přepsat i už vyplněné německé texty novým překladem?")) return

    this.buttonTarget.disabled = true
    this.show("Překládám…")
    try {
      const response = await fetch(this.urlValue, {
        method: "POST",
        headers: { "Content-Type": "application/json", "Accept": "application/json",
                   "X-CSRF-Token": document.querySelector("meta[name='csrf-token']")?.content },
        body: JSON.stringify({ texts: pairs.map(([czech]) => czech.value) })
      })
      const data = await response.json()
      if (!response.ok) return this.show(data.error || "Překlad se nepovedl.")

      pairs.forEach(([, german], index) => { german.value = data.translations[index] })
      this.show("Přeloženo. Zkontrolujte texty a uložte.")
    } catch (error) {
      this.show("Překlad se nepovedl, zkuste to prosím znovu.")
    } finally {
      this.buttonTarget.disabled = false
    }
  }

  show(message) {
    this.statusTarget.textContent = message
  }
}
