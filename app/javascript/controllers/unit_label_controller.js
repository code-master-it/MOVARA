import { Controller } from "@hotwired/stimulus"

// Keeps labels that mention a unit in sync with the unit control they depend on:
// a select, or a group of radios where only the checked one counts. Controls and
// labels are paired by data-unit-label-key; each label carries its text in
// data-unit-label-template, with __unit__ where the unit goes.
export default class extends Controller {
  static targets = ["select", "label"]

  connect() {
    this.selectTargets
      .filter((control) => control.type !== "radio" || control.checked)
      .forEach((control) => this.refresh(control))
  }

  update(event) {
    this.refresh(event.target)
  }

  refresh(select) {
    const key = select.dataset.unitLabelKey

    this.labelTargets
      .filter((label) => label.dataset.unitLabelKey === key)
      .forEach((label) => {
        label.textContent = label.dataset.unitLabelTemplate.replace("__unit__", select.value)
      })
  }
}
