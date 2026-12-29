import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["hero"]

  connect() {
    this.revealObserver = new IntersectionObserver((entries) => {
      entries.forEach((entry) => {
        if (entry.isIntersecting) {
          entry.target.classList.add("is-visible")
          this.revealObserver.unobserve(entry.target)
        }
      })
    }, { threshold: 0.15 })

    this.element.querySelectorAll("[data-reveal]").forEach((element) => {
      if (element.getBoundingClientRect().top < window.innerHeight) element.classList.add("is-visible")
      else this.revealObserver.observe(element)
    })

    this.element.classList.add("landing--motion")

    this.onScroll = this.onScroll.bind(this)
    window.addEventListener("scroll", this.onScroll, { passive: true })
    this.onScroll()
  }

  disconnect() {
    this.revealObserver?.disconnect()
    window.removeEventListener("scroll", this.onScroll)
    if (this.frame) cancelAnimationFrame(this.frame)
  }

  onScroll() {
    if (this.frame) return
    this.frame = requestAnimationFrame(() => {
      this.frame = null
      if (!this.hasHeroTarget) return

      const bounds = this.heroTarget.getBoundingClientRect()
      const progress = Math.min(1, Math.max(0, -bounds.top / Math.max(bounds.height, 1)))
      this.heroTarget.style.setProperty("--scroll-progress", progress.toFixed(3))
    })
  }
}