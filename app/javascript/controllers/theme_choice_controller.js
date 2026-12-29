import { Controller } from "@hotwired/stimulus"

const STORAGE_KEY = "movara_theme"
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

// Keep theme radios and the marketing-page toggle in sync with the saved choice.
export default class extends Controller {
  static targets = ["option", "toggle"]

  connect() {
    this.sync()
  }

  choose(event) {
    const preference = event.target.value
    this.applyPreference(preference)
  }

  toggle() {
    const currentTheme = document.documentElement.dataset.theme === "dark" ? "dark" : "light"
    this.applyPreference(currentTheme === "dark" ? "light" : "dark")
  }

  applyPreference(preference) {
    localStorage.setItem(STORAGE_KEY, preference)

    const theme = themeFor(preference)
    document.documentElement.dataset.theme = theme
    document.documentElement.classList.toggle("dark", theme === "dark")
    const themeColor = document.querySelector('meta[name="theme-color"]')
    if (themeColor) themeColor.content = theme === "dark" ? "#0f172a" : "#fdfaf9"
    document.dispatchEvent(new CustomEvent("movara:themechange", { detail: { theme } }))
    this.sync()
  }

  sync() {
    const preference = savedPreference()
    this.optionTargets.forEach((option) => { option.checked = option.value === preference })
    this.toggleTargets.forEach((button) => {
      const nextLabel = themeFor(preference) === "dark" ? button.dataset.themeLightLabel : button.dataset.themeDarkLabel
      button.setAttribute("aria-label", nextLabel)
      button.setAttribute("title", nextLabel)
      button.setAttribute("aria-pressed", String(themeFor(preference) === "dark"))
      const icon = button.querySelector("span")
      if (icon) icon.textContent = themeFor(preference) === "dark" ? "☀" : "☾"
    })
  }
}
