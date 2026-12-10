import { Controller } from "@hotwired/stimulus"

// Closes <details> popovers (app tab bar "Log" and "More") on outside click or Escape.
export default class extends Controller {
  static targets = ["panel"]

  close(event) {
    this.panelTargets.forEach(panel => {
      if (!panel.open) return
      if (event.type === "keydown" || !panel.contains(event.target)) {
        panel.open = false
        if (event.type === "keydown") panel.querySelector("summary")?.focus()
      }
    })
  }

  // Only one popover open at a time.
  toggle(event) {
    const opened = event.currentTarget
    if (!opened.open) return
    this.panelTargets.forEach(panel => {
      if (panel !== opened) panel.open = false
    })
  }
}
