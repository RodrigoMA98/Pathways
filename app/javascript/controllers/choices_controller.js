import { Controller } from "@hotwired/stimulus"

// Keeps the "Your choices" form in sync with the page.
// - Submits the form whenever a control changes (no submit button).
// - Shows the slider value next to the slider while it is dragged.
// - Resets the borrow slider to the education level's typical amount.
// No finance math lives here.
export default class extends Controller {
  static targets = ["borrow"]

  submit() {
    this.element.requestSubmit()
  }

  show(event) {
    const slider = event.target
    if (slider.type !== "range") return

    this.#showValue(slider)
  }

  resetBorrow(event) {
    const option = event.target.selectedOptions[0]
    this.borrowTarget.value = option.dataset.borrow || 0
    this.#showValue(this.borrowTarget)
  }

  #showValue(slider) {
    const output = slider.closest("[data-field]").querySelector("output")
    const value = Number(slider.value)

    if (slider.dataset.format === "money") {
      output.textContent = `$${value.toLocaleString("en-US")}`
    } else if (slider.dataset.format === "percent") {
      output.textContent = `${value}%`
    } else {
      output.textContent = value
    }
  }
}
