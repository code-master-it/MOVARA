import { Controller } from "@hotwired/stimulus"

// Opens and closes the account menu: the trigger toggles it; Escape, a click
// outside or tabbing away closes it. The theme choice inside has its own
// controller (theme-choice).
export default class extends Controller {
  static targets = ["trigger", "dropdown", "chevron"]

  connect() {
    this.handleOutsideClick = this.handleOutsideClick.bind(this)
    this.handleKeydown = this.handleKeydown.bind(this)
    this.handleFocusOut = this.handleFocusOut.bind(this)

    document.addEventListener("click", this.handleOutsideClick)
    document.addEventListener("keydown", this.handleKeydown)
    this.element.addEventListener("focusout", this.handleFocusOut)
  }

  disconnect() {
    document.removeEventListener("click", this.handleOutsideClick)
    document.removeEventListener("keydown", this.handleKeydown)
    this.element.removeEventListener("focusout", this.handleFocusOut)
  }

  isOpen() {
    return !this.dropdownTarget.classList.contains("hidden")
  }

  toggleMenu(event) {
    event.stopPropagation()
    if (this.isOpen()) {
      this.closeMenu()
    } else {
      this.openMenu()
    }
  }

  openMenu() {
    this.dropdownTarget.classList.remove("hidden")
    this.triggerTarget.setAttribute("aria-expanded", "true")
    // Rotate chevron up
    if (this.hasChevronTarget) {
      this.chevronTarget.classList.add("rotate-180")
    }
    this.dropdownTarget.querySelector("a[href], button:not([disabled])")?.focus()
  }

  closeMenu({ restoreFocus = false } = {}) {
    this.dropdownTarget.classList.add("hidden")
    this.triggerTarget.setAttribute("aria-expanded", "false")
    // Rotate chevron back down
    if (this.hasChevronTarget) {
      this.chevronTarget.classList.remove("rotate-180")
    }
    if (restoreFocus) this.triggerTarget.focus()
  }

  handleOutsideClick(event) {
    if (this.isOpen() && !this.element.contains(event.target)) {
      this.closeMenu()
    }
  }

  handleKeydown(event) {
    if (event.key === "Escape" && this.isOpen()) {
      event.preventDefault()
      this.closeMenu({ restoreFocus: true })
    }
  }

  handleFocusOut(event) {
    if (this.isOpen() && event.relatedTarget && !this.element.contains(event.relatedTarget)) {
      this.closeMenu()
    }
  }
}
