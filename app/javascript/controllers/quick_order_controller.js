import { Controller } from "@hotwired/stimulus"

// The "Rychlá objednávka" in the home page's hero: rows of drop-downs built
// from the e-shop's stock (QuickOrderCatalog), an approximate total, and the
// chosen variants sent to the cart (CartItemsController#quick).
//
// Firewood: variant (loose / stacked) → wood → length → amount. Where one
// variant covers the choice (a crate of 1 PRM) the amount is how many of it;
// where there are several (containers of 5, 10, 13 PRM) it picks one.
// Lumber: product → size → length, and a number of pieces.
//
// Each drop-down shows its choice over the real (see-through) <select>: the
// value in blue, its unit or kind after it ("33" cm, "Akát" Tvrdé dřevo).
const BEDNY = "bedny"
const KONTEJNER = "kontejner"
const MAX_MULTIPLE = 20
const DEFAULT_PRM = 5
// Items shown at once beside the top categories; more scroll (see the CSS).
const VISIBLE_ROWS = 1
// "33 cm", "3 000 mm", "2,5 PRM", "100×24 mm – I. třída": the number, the rest.
const NUMBER_AND_UNIT = /^(\d+(?:[ \u00a0]\d{3})*(?:[.,]\d+)?(?:\s*[×x]\s*\d+(?:[.,]\d+)?)*)\s+(\D.*)$/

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
    const section = this.activeSection
    if (!this.appendRow(section)) return
    const rows = this.rowsIn(section)
    rows.scrollTop = rows.scrollHeight
    this.position(section)
  }

  scrolled(event) {
    this.position(event.currentTarget.closest("fieldset"))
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
      if (on) this.position(section)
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
      const box = document.createElement("span")
      const extra = document.createElement("span")
      extra.setAttribute("aria-hidden", "true")
      if (name === "pieces") {
        box.className = "quick-order-number"
        extra.className = "quick-order-suffix"
        extra.textContent = this.labelsValue.unit_pieces
        box.append(control, extra)
      } else {
        box.className = "quick-order-select"
        extra.className = "quick-order-face"
        box.append(extra, control)
      }
      field.append(caption, box)
      row.append(field)
    })

    const remove = document.createElement("button")
    remove.type = "button"
    remove.className = "quick-order-remove"
    remove.textContent = "X"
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
    this.fit(section)
    this.refresh(row)
    return row
  }

  removeRow(row) {
    const rows = row.parentElement
    const section = rows.closest("fieldset")
    row.remove()
    if (!rows.children.length) this.appendRow(section)
    this.fit(section)
    this.update()
  }

  fit(section) {
    section.classList.toggle("is-scrolling", this.rowsIn(section).children.length > VISIBLE_ROWS)
    this.position(section)
  }

  // "2/3" over the list while it scrolls: which item is showing.
  position(section) {
    const counter = section.querySelector(".quick-order-position")
    if (!counter) return
    const list = this.rowsIn(section)
    const rows = [...list.children]
    if (rows.length <= VISIBLE_ROWS) {
      counter.textContent = ""
      return
    }
    const top = list.getBoundingClientRect().top
    const current = Math.max(rows.findIndex((row) => row.getBoundingClientRect().bottom > top + 4), 0) + 1
    counter.textContent = `${current}/${rows.length}`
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

    // Hard woods first, each kind in alphabetical order.
    const collator = new Intl.Collator(document.documentElement.lang || "cs")
    const withGroup = products.map((product, index) => [product, index])
      .filter(([product]) => product.groups[group]?.length)
      .sort(([a], [b]) => (b.hard === true) - (a.hard === true) || collator.compare(a.title, b.title))
    const productIndex = this.fill(row, "product", withGroup.map(([product, index]) => [String(index), product.title, product.hardness, product.title, product.hardness]))
    const variants = products[productIndex]?.groups[group] || []

    const lengths = this.byLength([...new Set(variants.map((variant) => variant.length))])
    const length = this.fill(row, "length", lengths.map((l) => [l, l]), lengths.includes("33 cm") ? "33 cm" : undefined)
    const matching = variants.filter((variant) => variant.length === length)
    if (!matching.length) return null

    // Unless the customer chose otherwise, 5 PRM where it is offered.
    const unit = this.labelsValue.unit_prm
    if (matching.length === 1) {
      const variant = matching[0]
      const count = Number(this.fill(row, "amount", Array.from({ length: MAX_MULTIPLE }, (_, i) => [String(i + 1), `${this.number(variant.amount * (i + 1))} ${unit}`]), String(DEFAULT_PRM / variant.amount)))
      return { variant, quantity: count }
    }
    const pick = this.fill(row, "amount", matching.map((variant, i) => [String(i), `${this.number(variant.amount)} ${unit}`]), String(matching.findIndex((variant) => variant.amount === DEFAULT_PRM)))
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

  // Puts the options ([value, text, group, shown value, shown rest]) into a
  // drop-down, under a heading per group (hard / soft wood), keeping the
  // current choice when it is still offered (else the preferred one, else the
  // first). Returns the value.
  fill(row, name, options, preferred) {
    const select = row.querySelector(`select[data-field=${name}]`)
    const current = select.value
    const values = options.map(([value]) => value)
    const key = JSON.stringify(options)
    if (select.dataset.options !== key) {
      select.dataset.options = key
      const children = []
      let heading = null
      options.forEach(([value, text, group, main, rest]) => {
        const option = new Option(text, value)
        const [number, unit] = main === undefined ? this.split(text) : [main, rest || ""]
        option.dataset.main = number
        option.dataset.rest = unit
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
    this.paint(select)
    return select.value
  }

  // Shows the chosen option on the drop-down's face.
  paint(select) {
    const face = select.parentElement.querySelector(".quick-order-face")
    const option = select.selectedOptions[0]
    if (!face) return
    face.replaceChildren()
    if (!option) return
    const main = document.createElement("span")
    main.className = "quick-order-face-main"
    main.textContent = option.dataset.main
    face.append(main)
    if (option.dataset.rest) face.append(" ", option.dataset.rest)
  }

  split(text) {
    const match = text.match(NUMBER_AND_UNIT)
    return match ? [match[1], match[2]] : [text, ""]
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
