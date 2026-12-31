import { Controller } from "@hotwired/stimulus"

// The "Rychlá objednávka" in the home page's hero: rows of drop-downs built
// from the e-shop's stock (QuickOrderCatalog), an approximate total, and the
// chosen lines sent to the cart (CartItemsController#quick).
//
// The buttons in the head switch the firewood and the lumber list on and off,
// as in the inquiry form: one or both, at least one stays on.
//
// Firewood: variant (loose / stacked) → wood → length → amount. Where one
// variant covers the choice (a crate of 1 PRM) the amount is how many of it;
// where there are several (containers of 5, 10, 13 PRM) it picks one.
// Lumber: product → size → length, and a number of pieces.
//
// "Vlastní", last in the amount, the size and the length, lets the customer
// type their own: PRM (whole crates, or a container between the smallest and
// the largest), width × height and length in mm. It's priced as the server
// prices it (CustomLine): the ceník's price per PRM or per m³, plus the VAT
// where the ceník is without it.
//
// Each drop-down shows its choice over the real (see-through) <select>: the
// value in blue, its unit or kind after it ("33" cm, "Akát" Tvrdé dřevo).
const BEDNY = "bedny"
const KONTEJNER = "kontejner"
const CUSTOM = "__custom__"
const MAX_MULTIPLE = 20
const DEFAULT_PRM = 5
// As CartItemsController::QUICK_ORDER_MAX_LINES / _MAX_QUANTITY.
const MAX_ROWS = 20
const MAX_QUANTITY = 100
// Items shown at once beside the top categories; more scroll (see the CSS).
const VISIBLE_ROWS = 1
// What a row sends: a variant and how many, or a line of the customer's own.
const HIDDEN_FIELDS = ["catalog_variant_id", "quantity", "product_id", "width_mm", "height_mm", "length_mm", "grade", "variant_group", "length_label", "amount"]
// "33 cm", "3 000 mm", "2,5 PRM", "100×24 mm – I. třída": the number, the rest.
const NUMBER_AND_UNIT = /^(\d+(?:[ \u00a0]\d{3})*(?:[.,]\d+)?(?:\s*[×x]\s*\d+(?:[.,]\d+)?)*)\s+(\D.*)$/

export default class extends Controller {
  static targets = ["tab", "section", "rows", "total", "submit"]
  static values = { catalog: Object, labels: Object }

  connect() {
    this.sectionTargets.forEach((section) => {
      if (!this.rowsIn(section).children.length) this.appendRow(section)
    })
    if (!this.tabTargets.some((tab) => tab.classList.contains("active"))) this.tabTargets[0]?.classList.add("active")
    this.apply()
  }

  toggle(event) {
    const tab = event.currentTarget
    const on = !tab.classList.contains("active")
    if (!on && this.kinds.length === 1) return
    tab.classList.toggle("active", on)
    this.apply()
  }

  addRow(event) {
    const kind = event.currentTarget.dataset.kind || this.kinds[0]
    const section = this.sectionTargets.find((candidate) => candidate.dataset.kind === kind)
    if (!section || this.rows.length >= MAX_ROWS || !this.appendRow(section)) return
    const rows = this.rowsIn(section)
    rows.scrollTop = rows.scrollHeight
    this.position(section)
  }

  scrolled(event) {
    this.position(event.currentTarget.closest("fieldset"))
  }

  submit(event) {
    if (!this.rows.some((row) => row._choice)) event.preventDefault()
  }

  // --- sections -------------------------------------------------------------

  // The kinds switched on.
  get kinds() {
    return this.tabTargets.filter((tab) => tab.classList.contains("active")).map((tab) => tab.dataset.kind)
  }

  apply() {
    const kinds = this.kinds
    this.tabTargets.forEach((tab) => tab.setAttribute("aria-pressed", String(kinds.includes(tab.dataset.kind))))
    this.sectionTargets.forEach((section) => {
      const on = kinds.includes(section.dataset.kind)
      section.hidden = !on
      section.disabled = !on
      if (on) this.position(section)
    })
    this.element.classList.toggle("is-both", kinds.length > 1)
    this.update()
  }

  // The rows of the lists switched on.
  get rows() {
    return this.sectionTargets.filter((section) => !section.disabled).flatMap((section) => [...section.querySelectorAll(".quick-order-row")])
  }

  rowsIn(section) {
    return section.querySelector("[data-quick-order-target='rows']")
  }

  appendRow(section) {
    const kind = section.dataset.kind
    const products = kind === "lumber" ? this.catalogValue.lumber : this.catalogValue.firewood
    if (!products?.length) return

    const l = this.labelsValue
    const row = document.createElement("div")
    row.className = "quick-order-row"
    row.dataset.kind = kind
    row._last = {}
    // [field, caption, the boxes of its "Vlastní" ([key, caption, unit]) ]
    const fields = kind === "lumber"
      ? [["product", l.label_product], ["size", l.label_size, [["width", l.label_width], ["height", l.label_height, l.unit_mm]]],
          ["length", l.label_length, [["length", l.label_length, l.unit_mm]]], ["pieces", l.label_pieces]]
      : [["group", l.label_variant], ["product", l.label_wood], ["length", l.label_length], ["amount", l.label_amount, [["amount", l.label_amount, l.unit_prm]]]]

    fields.forEach(([name, label, custom]) => {
      const field = document.createElement("label")
      field.className = `quick-order-field quick-order-field-${name}`
      const caption = document.createElement("span")
      caption.className = "quick-order-label"
      caption.textContent = label
      field.append(caption, name === "pieces" ? this.piecesBox(row) : this.selectBox(row, name, custom))
      row.append(field)
    })

    const remove = document.createElement("button")
    remove.type = "button"
    remove.className = "quick-order-remove"
    remove.textContent = "X"
    remove.setAttribute("aria-label", l.remove_row)
    remove.addEventListener("click", () => this.removeRow(row))
    row.append(remove)

    for (const name of HIDDEN_FIELDS) {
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

  // A drop-down: the face, the see-through <select> over it, and the boxes
  // the customer types into when they choose "Vlastní".
  selectBox(row, name, custom) {
    const box = document.createElement("span")
    box.className = "quick-order-select"
    const face = document.createElement("span")
    face.className = "quick-order-face"
    face.setAttribute("aria-hidden", "true")
    const select = document.createElement("select")
    select.dataset.field = name
    select.addEventListener("change", () => {
      this.refresh(row)
      if (select.value.startsWith(CUSTOM)) this.focusCustom(box)
    })
    box.append(face, select)
    if (custom) box.append(this.customBox(row, custom))
    return box
  }

  customBox(row, boxes) {
    const custom = document.createElement("span")
    custom.className = "quick-order-custom"
    custom.hidden = true
    // A click beside the numbers (on "×", "mm") goes to a number, not to the
    // drop-down the label would pick.
    custom.addEventListener("click", (event) => {
      if (event.target instanceof HTMLInputElement) return
      event.preventDefault()
      this.focusCustom(custom)
    })
    // The unit after the last box is the unit of them all ("120 × 40 mm").
    const unitOfAll = boxes.at(-1)[2]
    boxes.forEach(([key, caption, unit], index) => {
      if (index) custom.append(this.text("×", "quick-order-custom-times"))
      const input = this.numberInput()
      input.dataset.custom = key
      input.value = ""
      input.required = true
      input.disabled = true
      input.setAttribute("aria-label", `${caption} (${unitOfAll})`)
      input.addEventListener("input", () => this.refresh(row))
      custom.append(input)
      if (unit) custom.append(this.text(unit, "quick-order-custom-unit"))
    })
    return custom
  }

  piecesBox(row) {
    const box = document.createElement("span")
    box.className = "quick-order-number"
    const input = this.numberInput()
    input.dataset.field = "pieces"
    input.addEventListener("input", () => this.refresh(row))
    box.append(input, this.text(this.labelsValue.unit_pieces, "quick-order-suffix"))
    return box
  }

  text(content, className) {
    const span = document.createElement("span")
    span.className = className
    span.setAttribute("aria-hidden", "true")
    span.textContent = content
    return span
  }

  // Taking out a list's last item switches the list off while the other
  // is on; the only list shown starts again with a fresh item.
  removeRow(row) {
    const rows = row.parentElement
    const section = rows.closest("fieldset")
    row.remove()
    if (!rows.children.length) {
      this.appendRow(section)
      if (this.kinds.length > 1) {
        this.tabTargets.find((tab) => tab.dataset.kind === section.dataset.kind)?.classList.remove("active")
        this.apply()
        return
      }
    }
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
    input.max = String(MAX_QUANTITY)
    input.step = "1"
    input.value = "1"
    input.inputMode = "numeric"
    return input
  }

  // --- one row --------------------------------------------------------------

  refresh(row) {
    const choice = row.dataset.kind === "lumber" ? this.refreshLumber(row) : this.refreshFirewood(row)
    const values = { catalog_variant_id: choice?.variantId, quantity: choice?.quantity, ...choice?.custom }
    row.querySelectorAll("[data-hidden]").forEach((input) => { input.value = values[input.dataset.hidden] ?? "" })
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
    const product = products[productIndex]
    const variants = product?.groups[group] || []

    const lengths = this.byLength([...new Set(variants.map((variant) => variant.length))])
    const length = this.fill(row, "length", lengths.map((l) => [l, l]), lengths.includes("33 cm") ? "33 cm" : undefined)
    const matching = variants.filter((variant) => variant.length === length)
    if (!matching.length) {
      this.customMode(row, "amount", false)
      return null
    }

    // Unless the customer chose otherwise, 5 PRM where it is offered.
    const unit = this.labelsValue.unit_prm
    const own = [CUSTOM, this.labelsValue.custom]
    if (matching.length === 1) {
      // One size: how many of it, or the customer's PRM in whole ones.
      const variant = matching[0]
      const counts = Array.from({ length: MAX_MULTIPLE }, (_, i) => [String(i + 1), `${this.number(variant.amount * (i + 1))} ${unit}`])
      const count = this.fill(row, "amount", [...counts, own], String(DEFAULT_PRM / variant.amount))
      if (count !== CUSTOM) {
        this.customMode(row, "amount", false)
        row._last.amount = variant.amount * Number(count)
        return this.variantChoice(variant, Number(count))
      }
      const { amount } = this.customMode(row, "amount", true, { amount: [variant.amount, variant.amount * MAX_QUANTITY, variant.amount] }, row._last)
      const prm = this.typed(amount)
      return prm ? this.variantChoice(variant, Math.round(prm / variant.amount)) : null
    }

    // Containers of several sizes: one of them, or the customer's own size
    // between the smallest and the largest.
    const range = product.custom?.groups?.[group]?.[length]
    const sizes = matching.map((variant, i) => [String(i), `${this.number(variant.amount)} ${unit}`])
    const pick = this.fill(row, "amount", range ? [...sizes, own] : sizes, String(matching.findIndex((variant) => variant.amount === DEFAULT_PRM)))
    if (pick !== CUSTOM) {
      this.customMode(row, "amount", false)
      row._last.amount = matching[Number(pick)]?.amount
      return this.variantChoice(matching[Number(pick)], 1)
    }
    const { amount } = this.customMode(row, "amount", true, { amount: [range.min, range.max, 1] }, row._last)
    const prm = this.typed(amount)
    if (!prm) return null
    const same = matching.find((variant) => variant.amount === prm)
    if (same) return this.variantChoice(same, 1)

    const vat = product.custom.vat_rate
    const czk = this.withVat(Math.round(range.czk * prm), vat)
    const eur = range.eur == null ? null : this.cents(this.withVat(this.cents(range.eur * prm), vat, true))
    return { ...this.inCurrency(czk, eur), quantity: 1, custom: { product_id: product.id, variant_group: group, length_label: length, amount: prm } }
  }

  refreshLumber(row) {
    const products = this.catalogValue.lumber
    const productIndex = this.fill(row, "product", products.map((product, index) => [String(index), product.title]))
    const product = products[productIndex]
    const variants = product?.variants || []
    const custom = product?.custom

    // The sizes in stock, then "Vlastní" (per grade, where there are more),
    // unless both width and height have one value only (Prkna: 100×24 mm).
    const sizes = [...new Set(variants.map((variant) => variant.size))].map((s) => [s, s])
    const fixedSize = custom && custom.width[0] === custom.width[1] && custom.height[0] === custom.height[1]
    const ownSizes = fixedSize ? [] : (custom?.grades || []).map((grade, i) => [`${CUSTOM}:${i}`, grade ? `${this.labelsValue.custom} – ${grade.label}` : this.labelsValue.custom])
    const size = this.fill(row, "size", [...sizes, ...ownSizes])
    const ownSize = size.startsWith(CUSTOM)

    // The lengths of that size (of any size for one's own), then "Vlastní".
    const lengths = this.byLength([...new Set(variants.filter((variant) => ownSize || variant.size === size).map((variant) => variant.length))])
    const length = this.fill(row, "length", [...lengths.map((l) => [l, l]), ...(custom ? [[CUSTOM, this.labelsValue.custom]] : [])])
    const ownLength = length === CUSTOM

    const input = row.querySelector("[data-field=pieces]")
    const pieces = Math.min(Math.max(parseInt(input.value, 10) || 0, 0), MAX_QUANTITY)

    let width, height, grade, lengthMm
    if (ownSize) {
      const boxes = this.customMode(row, "size", true, { width: custom.width, height: custom.height }, row._last)
      width = this.typed(boxes.width)
      height = this.typed(boxes.height)
      grade = custom.grades[Number(size.split(":")[1])]?.grade ?? null
    } else {
      this.customMode(row, "size", false)
      const sample = variants.find((variant) => variant.size === size)
      ;[width, height, grade] = [sample?.width, sample?.height, sample?.grade ?? null]
      Object.assign(row._last, { width, height })
    }
    if (ownLength) {
      lengthMm = this.typed(this.customMode(row, "length", true, { length: custom.length }, row._last).length)
    } else {
      this.customMode(row, "length", false)
      lengthMm = variants.find((variant) => variant.length === length)?.length_mm
      row._last.length = lengthMm
    }
    if (!(pieces > 0)) return null

    if (!ownSize && !ownLength) {
      const variant = variants.find((v) => v.size === size && v.length === length)
      return variant ? this.variantChoice(variant, pieces) : null
    }
    if (!width || !height || !lengthMm) return null

    // The cut of a variant in stock is that variant.
    const graded = custom.grades[0] !== null
    const same = variants.find((v) => v.width === width && v.height === height && v.length_mm === lengthMm && (!graded || v.grade === grade))
    if (same) return this.variantChoice(same, pieces)

    const perM3 = custom.per_m3[graded ? grade : ""]
    if (perM3 == null) return null
    const czk = this.withVat(Math.round(width * height * lengthMm * perM3 / 1e9), custom.vat_rate)
    return { ...this.inCurrency(czk, null), quantity: pieces, custom: { product_id: product.id, width_mm: width, height_mm: height, length_mm: lengthMm, grade: graded ? grade : "" } }
  }

  variantChoice(variant, quantity) {
    return variant && quantity > 0 ? { variantId: variant.id, price: variant.price, exact: variant.exact, quantity } : null
  }

  // Shows or hides the boxes of a drop-down's "Vlastní" and sets their limits
  // ({ key: [min, max, step] }). Coming to them, each box starts at the row's
  // last choice, kept within its limits; a size with one value only is fixed.
  // Returns the boxes by key.
  customMode(row, name, on, limits = {}, start = {}) {
    const box = row.querySelector(`select[data-field=${name}]`)?.parentElement
    const custom = box?.querySelector(".quick-order-custom")
    if (!custom) return {}
    const key = on ? JSON.stringify(limits) : ""
    const coming = on && box.dataset.limits !== key
    box.dataset.limits = key
    box.classList.toggle("is-custom", on)
    // The arrow left of the numbers goes back to the list.
    box.querySelector("select").title = on ? this.labelsValue.custom_list : ""
    custom.hidden = !on
    const inputs = {}
    custom.querySelectorAll("input").forEach((input) => {
      input.disabled = !on
      if (!on) return
      const [min, max, step = 1] = limits[input.dataset.custom]
      Object.assign(input, { min: String(min), max: String(max), step: String(step) })
      const fixed = min === max
      input.readOnly = fixed
      input.tabIndex = fixed ? -1 : 0
      input.style.width = fixed ? `${String(min).length + 1}ch` : ""
      if (fixed) {
        input.value = String(min)
      } else if (coming) {
        const last = Number(start[input.dataset.custom])
        input.value = last ? String(Math.min(Math.max(Math.round(last / step) * step, min), max)) : ""
      }
      // A message of an earlier "Vložit do košíku" no longer applies.
      if (coming || fixed) input.setCustomValidity("")
      inputs[input.dataset.custom] = input
    })
    return inputs
  }

  focusCustom(box) {
    const input = [...box.querySelectorAll(".quick-order-custom input")].find((candidate) => !candidate.readOnly && !candidate.disabled)
    if (!input) return
    input.focus()
    input.select()
  }

  // A box's whole number when it's within its limits, else null.
  typed(input) {
    if (!input || input.value.trim() === "" || !(input.readOnly || input.validity.valid)) return null
    const value = Number(input.value)
    return Number.isInteger(value) && value > 0 ? value : null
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

  // --- prices ---------------------------------------------------------------

  // As VatRule#customer_price(_eur): the VAT on top where the ceník is without.
  withVat(amount, rate, cents = false) {
    if (!rate) return amount
    const value = amount * (100 + rate) / 100
    return cents ? this.cents(value) : Math.round(value)
  }

  cents(value) {
    return Math.round(value * 100) / 100
  }

  // The price in the page's currency: Kč, or € (the ceník's, else converted).
  inCurrency(czk, eur) {
    if (this.catalogValue.currency !== "eur") return { price: czk, exact: true }
    if (eur != null) return { price: eur, exact: true }
    return { price: this.cents(czk / this.catalogValue.czk_per_eur), exact: false }
  }

  // --- total ----------------------------------------------------------------

  update() {
    if (!this.hasTotalTarget) return
    const rows = this.rows
    const choices = rows.map((row) => row._choice).filter(Boolean)
    const total = choices.reduce((sum, { price, quantity }) => sum + price * quantity, 0)
    const exact = choices.every(({ exact }) => exact)
    this.totalTarget.textContent = this.money(total, exact)
    // A size of the customer's own that isn't right yet keeps the button on,
    // so that the browser says what is wrong with it.
    const typing = rows.some((row) => !row._choice && row.querySelector(".quick-order-select.is-custom"))
    this.submitTarget.disabled = choices.length === 0 && !typing
    this.element.querySelectorAll(".quick-order-add").forEach((button) => { button.disabled = rows.length >= MAX_ROWS })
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
