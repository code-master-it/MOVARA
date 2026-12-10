import { Controller } from "@hotwired/stimulus"

// Dashboard week: picking a day (its header or any of its cells) marks the
// column and shows what can be logged for that day. Picking it again, or
// Escape, closes it.
export default class extends Controller {
  static targets = ["column", "button", "panel", "hint"]

  select({ params: { date } }) {
    this.render(this.selected === date ? null : date)
  }

  clear() {
    this.render(null)
  }

  render(date) {
    this.selected = date

    this.columnTargets.forEach((cell) => cell.classList.toggle("is-selected", cell.dataset.date === date))
    this.buttonTargets.forEach((button) => {
      button.setAttribute("aria-pressed", String(button.dataset.weekDayDateParam === date))
    })
    this.panelTargets.forEach((panel) => { panel.hidden = panel.dataset.date !== date })
    if (this.hasHintTarget) this.hintTarget.hidden = date !== null
  }
}
