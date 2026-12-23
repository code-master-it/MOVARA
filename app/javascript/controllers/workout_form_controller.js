import { Controller } from "@hotwired/stimulus"

// Shows the fields that belong to the chosen sport and disables the others,
// so hidden inputs are not submitted (swimming, yoga and martial arts all
// post details[style], and the last one in the form would win). Also previews the
// pace and speed that Running and Cycling work out on save.
export default class extends Controller {
  static targets = [
    "type",
    "distanceField",
    "distance",
    "duration",
    "pace",
    "speed",
    "runningFields",
    "walkingFields",
    "cyclingFields",
    "swimmingFields",
    "weightliftingFields",
    "yogaFields",
    "soccerFields",
    "basketballFields",
    "tennisFields",
    "martialArtsFields"
  ]

  static DISTANCE_SPORTS = ["running", "walking", "cycling", "swimming"]
  static DISTANCE_REQUIRED_SPORTS = ["running", "walking", "cycling"]

  static SPORT_TARGETS = {
    running: "runningFields",
    walking: "walkingFields",
    cycling: "cyclingFields",
    swimming: "swimmingFields",
    weightlifting: "weightliftingFields",
    yoga: "yogaFields",
    soccer: "soccerFields",
    basketball: "basketballFields",
    tennis: "tennisFields",
    martial_arts: "martialArtsFields"
  }

  connect() {
    this.toggleFields()
    this.calculate()
  }

  // A radio per sport on create, one hidden field on edit.
  get selectedType() {
    const input = this.typeTargets.find((element) => element.type !== "radio" || element.checked)
    return input ? input.value : ""
  }

  toggleFields() {
    const type = this.selectedType

    this.toggle(this.distanceFieldTarget, this.constructor.DISTANCE_SPORTS.includes(type))
    this.distanceTarget.required = this.constructor.DISTANCE_REQUIRED_SPORTS.includes(type)

    Object.entries(this.constructor.SPORT_TARGETS).forEach(([sport, target]) => {
      this.toggle(this[`${target}Target`], type === sport)
    })
  }

  // Same rounding as PaceFormatter and Cycling#calculate_average_speed.
  calculate() {
    const duration = Number(this.durationTarget.value)
    const distance = Number(this.distanceTarget.value)
    const ready = duration > 0 && distance > 0

    this.paceTarget.value = ready ? this.formatPace(duration, distance) : ""
    this.speedTarget.value = ready ? Math.round((distance / (duration / 60)) * 10) / 10 : ""
  }

  formatPace(duration, distance) {
    const seconds = Math.round((duration * 60) / distance)
    return `${Math.floor(seconds / 60)}'${String(seconds % 60).padStart(2, "0")}"`
  }

  toggle(element, visible) {
    element.style.display = visible ? "" : "none"

    element.querySelectorAll("input, select, textarea").forEach((field) => {
      if (field.dataset.workoutFormLocked) return
      field.disabled = !visible
    })
  }
}
