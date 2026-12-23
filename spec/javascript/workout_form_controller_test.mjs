import assert from "node:assert/strict"
import { readFile } from "node:fs/promises"
import test from "node:test"

const source = await readFile(new URL("../../app/javascript/controllers/workout_form_controller.js", import.meta.url), "utf8")
const controllerSource = source.replace(
  'import { Controller } from "@hotwired/stimulus"',
  "class Controller {}"
)
const { default: WorkoutFormController } = await import(
  `data:text/javascript;base64,${Buffer.from(controllerSource).toString("base64")}`
)

function calculate(duration, distance) {
  const controller = new WorkoutFormController()
  controller.durationTarget = { value: duration }
  controller.distanceTarget = { value: distance }
  controller.paceTarget = { value: "old" }
  controller.speedTarget = { value: "old" }
  controller.calculate()
  return [controller.paceTarget.value, controller.speedTarget.value]
}

test("works out pace and speed from duration and distance", () => {
  assert.deepEqual(calculate("30", "5.2"), [`5'46"`, 10.4])
  assert.deepEqual(calculate("45", "20"), [`2'15"`, 26.7])
})

test("carries rounded seconds into the minutes", () => {
  assert.equal(calculate("59.99", "10")[0], `6'00"`)
})

test("clears pace and speed while duration or distance is missing or zero", () => {
  assert.deepEqual(calculate("", "5"), ["", ""])
  assert.deepEqual(calculate("30", ""), ["", ""])
  assert.deepEqual(calculate("30", "0"), ["", ""])
})
