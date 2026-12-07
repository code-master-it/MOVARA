import { Controller } from "@hotwired/stimulus"

// Shows the fields that belong to the chosen sport and disables the others,
// so hidden inputs are not submitted (swimming, yoga and martial arts all
// post details[style], and the last one in the form would win).
export default class extends Controller {
  static targets = [
    "type",
    "distanceField",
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
  }

  // A radio per sport on create, one hidden field on edit.
  get selectedType() {
    const input = this.typeTargets.find((element) => element.type !== "radio" || element.checked)
    return input ? input.value : ""
  }

  toggleFields() {
    const type = this.selectedType

    this.toggle(this.distanceFieldTarget, this.constructor.DISTANCE_SPORTS.includes(type))

    Object.entries(this.constructor.SPORT_TARGETS).forEach(([sport, target]) => {
      this.toggle(this[`${target}Target`], type === sport)
    })
  }

  toggle(element, visible) {
    element.style.display = visible ? "" : "none"

    element.querySelectorAll("input, select, textarea").forEach((field) => {
      if (field.dataset.workoutFormLocked) return
      field.disabled = !visible
    })
  }
}
