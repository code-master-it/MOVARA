import { Controller } from "@hotwired/stimulus"

// Converts the height input when the height unit changes (m, ft or cm radios).
// The server parses and formats the value, so feet can be typed and shown as
// feet and inches (5'9"). The base label comes from a value, not from the DOM:
// reading textContent on connect would append the unit again when Turbo
// restores a cached page.
export default class extends Controller {
  static targets = ["input", "unit", "label"]
  static values = { label: String, placeholders: Object }

  connect() {
    this.currentUnit = this.checkedUnit
  }

  get checkedUnit() {
    return this.unitTargets.find((unit) => unit.checked)?.value
  }

  async convert(event) {
    const newUnit = event.target.value
    const oldUnit = this.currentUnit

    if (newUnit === oldUnit) return

    const rawValue = this.inputTarget.value.trim()
    if (rawValue) {
      this.setUnitsDisabled(true)
      try {
        const params = new URLSearchParams({ value: rawValue, from_unit: oldUnit, to_unit: newUnit, type: "height" })
        const response = await fetch(`/unit_conversions/convert?${params}`, {
          headers: { Accept: "application/json" }
        })
        if (!response.ok) throw new Error(`Conversion failed with status ${response.status}`)

        const data = await response.json()
        if (!Number.isFinite(data.value)) throw new Error("Conversion returned an invalid value")

        this.inputTarget.value = data.display
      } catch (error) {
        console.error("Failed to convert height", error)
        this.check(oldUnit)
        return
      } finally {
        this.setUnitsDisabled(false)
      }
    }

    this.inputTarget.placeholder = this.placeholdersValue[newUnit] || newUnit
    this.labelTarget.textContent = `${this.labelValue} (${newUnit})`
    this.currentUnit = newUnit
  }

  check(unit) {
    this.unitTargets.forEach((option) => { option.checked = option.value === unit })
  }

  setUnitsDisabled(disabled) {
    this.unitTargets.forEach((option) => { option.disabled = disabled })
  }
}
