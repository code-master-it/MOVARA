import { Controller } from "@hotwired/stimulus"

const STORAGE_KEY = "moventia_theme"
const PREFERENCES = ["light", "dark", "system"]
const darkScheme = window.matchMedia("(prefers-color-scheme: dark)")

const savedPreference = () => {
  const saved = localStorage.getItem(STORAGE_KEY)
  return PREFERENCES.includes(saved) ? saved : "light"
}

const themeFor = (preference) => {
  if (preference !== "system") return preference
  return darkScheme.matches ? "dark" : "light"
}

// Light, Dark or System (follows the device), as radios. The choice is kept in
// localStorage; System is resolved here and again on every page load (layout head).
export default class extends Controller {
  static targets = ["option"]

  connect() {
    this.sync()
  }

  choose(event) {
    const preference = event.target.value
    localStorage.setItem(STORAGE_KEY, preference)

    const theme = themeFor(preference)
    document.documentElement.dataset.theme = theme
    document.documentElement.classList.toggle("dark", theme === "dark")
    document.dispatchEvent(new CustomEvent("moventia:themechange", { detail: { theme } }))
    this.sync()
  }

  sync() {
    const preference = savedPreference()
    this.optionTargets.forEach((option) => { option.checked = option.value === preference })
  }
}
