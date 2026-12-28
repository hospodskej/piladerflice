import { Controller } from "@hotwired/stimulus"

// The "Rychlá objednávka" in the home page's hero: rows of drop-downs built
// from the e-shop's stock (QuickOrderCatalog), an approximate total, and the
// chosen variants sent to the cart (CartItemsController#quick).
//
// Firewood: variant (loose / stacked) → wood → length → amount. Where one
// variant covers the choice (a crate of 1 PRM) the amount is how many of it;
// where there are several (containers of 5, 10, 13 PRM) it picks one.
// Lumber: product → size → length, and a number of pieces.
const BEDNY = "bedny"
const KONTEJNER = "kontejner"
const MAX_MULTIPLE = 20

export default class extends Controller {
  static targets = ["tab", "section", "rows", "total", "submit"]
  static values = { catalog: Object, labels: Object }

  connect() {
    this.sectionTargets.forEach((section) => {
      if (!this.rowsIn(section).children.length) this.appendRow(section)
    })
    const active = this.tabTargets.find((tab) => tab.classList.contains("active")) || this.tabTargets[0]
    this.show(active?.dataset.kind || "firewood")
  }

  switch(event) {
    this.show(event.currentTarget.dataset.kind)
  }

  addRow() {
    this.appendRow(this.activeSection)
  }

  submit(event) {
    if (![...this.activeSection.querySelectorAll(".quick-order-row")].some((row) => row._choice)) event.preventDefault()
  }

  // --- sections -------------------------------------------------------------

  show(kind) {
    this.tabTargets.forEach((tab) => {
      const on = tab.dataset.kind === kind
      tab.classList.toggle("active", on)
      tab.setAttribute("aria-pressed", String(on))
    })
    this.sectionTargets.forEach((section) => {
      const on = section.dataset.kind === kind
      section.hidden = !on
      section.disabled = !on
    })
    this.update()
  }

  get activeSection() {
    return this.sectionTargets.find((section) => !section.hidden) || this.sectionTargets[0]
  }

  rowsIn(section) {
    return section.querySelector("[data-quick-order-target='rows']")
  }

  appendRow(section) {
    const kind = section.dataset.kind
    const products = kind === "lumber" ? this.catalogValue.lumber : this.catalogValue.firewood
    if (!products?.length) return

    const row = document.createElement("div")
    row.className = "quick-order-row"
    row.dataset.kind = kind
    const fields = kind === "lumber"
      ? [["product", this.labelsValue.label_product], ["size", this.labelsValue.label_size], ["length", this.labelsValue.label_length], ["pieces", this.labelsValue.label_pieces]]
      : [["group", this.labelsValue.label_variant], ["product", this.labelsValue.label_wood], ["length", this.labelsValue.label_length], ["amount", this.labelsValue.label_amount]]

    fields.forEach(([name, label]) => {
      const field = document.createElement("label")
      field.className = `quick-order-field quick-order-field-${name}`
      const caption = document.createElement("span")
      caption.className = "quick-order-label"
      caption.textContent = label
      const control = name === "pieces" ? this.numberInput() : document.createElement("select")
      control.dataset.field = name
      control.addEventListener("change", () => this.refresh(row))
      control.addEventListener("input", () => this.refresh(row))
      field.append(caption, control)
      row.append(field)
    })

    const remove = document.createElement("button")
    remove.type = "button"
    remove.className = "quick-order-remove"
    remove.textContent = "×"
    remove.setAttribute("aria-label", this.labelsValue.remove_row)
    remove.addEventListener("click", () => this.removeRow(row))
    row.append(remove)

    for (const name of ["catalog_variant_id", "quantity"]) {
      const hidden = document.createElement("input")
      hidden.type = "hidden"
      hidden.name = `items[][${name}]`
      hidden.value = ""
      hidden.dataset.hidden = name
      row.append(hidden)
    }

    this.rowsIn(section).append(row)
    this.refresh(row)
  }

  removeRow(row) {
    const rows = row.parentElement
    row.remove()
    if (!rows.children.length) this.appendRow(rows.closest("fieldset"))
    this.update()
  }

  numberInput() {
    const input = document.createElement("input")
    input.type = "number"
    input.min = "1"
    input.max = "100"
    input.step = "1"
    input.value = "1"
    input.inputMode = "numeric"
    return input
  }

  // --- one row --------------------------------------------------------------

  refresh(row) {
    const choice = row.dataset.kind === "lumber" ? this.refreshLumber(row) : this.refreshFirewood(row)
    row.querySelector("[data-hidden=catalog_variant_id]").value = choice ? choice.variant.id : ""
    row.querySelector("[data-hidden=quantity]").value = choice ? choice.quantity : ""
    row._choice = choice
    this.update()
  }

  refreshFirewood(row) {
    const products = this.catalogValue.firewood
    const groups = [BEDNY, KONTEJNER].filter((group) => products.some((product) => product.groups[group]?.length))
    const group = this.fill(row, "group", groups.map((g) => [g, g === BEDNY ? this.labelsValue.stacked : this.labelsValue.loose]))

    const withGroup = products.map((product, index) => [product, index]).filter(([product]) => product.groups[group]?.length)
    const productIndex = this.fill(row, "product", withGroup.map(([product, index]) => [String(index), product.title, product.hardness]))
    const variants = products[productIndex]?.groups[group] || []

    const lengths = this.byLength([...new Set(variants.map((variant) => variant.length))])
    const length = this.fill(row, "length", lengths.map((l) => [l, l]), lengths.includes("33 cm") ? "33 cm" : undefined)
    const matching = variants.filter((variant) => variant.length === length)
    if (!matching.length) return null

    const unit = this.labelsValue.unit_prm
    if (matching.length === 1) {
      const variant = matching[0]
      const count = Number(this.fill(row, "amount", Array.from({ length: MAX_MULTIPLE }, (_, i) => [String(i + 1), `${this.number(variant.amount * (i + 1))} ${unit}`])))
      return { variant, quantity: count }
    }
    const pick = this.fill(row, "amount", matching.map((variant, i) => [String(i), `${this.number(variant.amount)} ${unit}`]))
    return { variant: matching[Number(pick)], quantity: 1 }
  }

  refreshLumber(row) {
    const products = this.catalogValue.lumber
    const productIndex = this.fill(row, "product", products.map((product, index) => [String(index), product.title]))
    const variants = products[productIndex]?.variants || []

    const sizes = [...new Set(variants.map((variant) => variant.size))]
    const size = this.fill(row, "size", sizes.map((s) => [s, s]))
    const lengths = this.byLength([...new Set(variants.filter((variant) => variant.size === size).map((variant) => variant.length))])
    const length = this.fill(row, "length", lengths.map((l) => [l, l]))

    const variant = variants.find((v) => v.size === size && v.length === length)
    const input = row.querySelector("[data-field=pieces]")
    const pieces = Math.min(Math.max(parseInt(input.value, 10) || 0, 0), 100)
    return variant && pieces > 0 ? { variant, quantity: pieces } : null
  }

  // Puts the options ([value, text, group]) into a drop-down, under a heading
  // per group (hard / soft wood), keeping the current choice when it is still
  // offered (else the preferred one, else the first). Returns the value.
  fill(row, name, options, preferred) {
    const select = row.querySelector(`select[data-field=${name}]`)
    const current = select.value
    const values = options.map(([value]) => value)
    const key = JSON.stringify(options)
    if (select.dataset.options !== key) {
      select.dataset.options = key
      const children = []
      let heading = null
      options.forEach(([value, text, group]) => {
        const option = new Option(text, value)
        if (!group) return children.push(option)
        if (heading?.label !== group) {
          heading = document.createElement("optgroup")
          heading.label = group
          children.push(heading)
        }
        heading.append(option)
      })
      select.replaceChildren(...children)
    }
    select.value = values.includes(current) ? current : values.includes(preferred) ? preferred : values[0] ?? ""
    select.disabled = options.length === 0
    return select.value
  }

  byLength(lengths) {
    return lengths.sort((a, b) => parseFloat(a.replace(/\s/g, "")) - parseFloat(b.replace(/\s/g, "")))
  }

  // --- total ----------------------------------------------------------------

  update() {
    if (!this.hasTotalTarget) return
    const rows = [...this.activeSection.querySelectorAll(".quick-order-row")]
    const choices = rows.map((row) => row._choice).filter(Boolean)
    const total = choices.reduce((sum, { variant, quantity }) => sum + variant.price * quantity, 0)
    const exact = choices.every(({ variant }) => variant.exact)
    this.totalTarget.textContent = this.money(total, exact)
    this.submitTarget.disabled = choices.length === 0
  }

  money(amount, exact) {
    if (this.catalogValue.currency === "eur") {
      const [whole, cents] = (Math.round(amount * 100) / 100).toFixed(2).split(".")
      return `${exact ? "" : "≈ "}${whole.replace(/\B(?=(\d{3})+(?!\d))/g, ".")},${cents} €`
    }
    return `${String(Math.round(amount)).replace(/\B(?=(\d{3})+(?!\d))/g, " ")} Kč`
  }

  number(value) {
    return Number.isInteger(value) ? String(value) : String(value).replace(".", ",")
  }
}
