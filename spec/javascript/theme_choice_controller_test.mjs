import assert from "node:assert/strict"
import { readFile } from "node:fs/promises"
import test from "node:test"

let preference = "light"
globalThis.window = { matchMedia: () => ({ matches: false }) }
globalThis.localStorage = {
  getItem: () => preference,
  setItem: (_key, value) => { preference = value }
}
globalThis.CustomEvent = class { constructor(type, options) { this.type = type; this.detail = options.detail } }
globalThis.document = {
  documentElement: { dataset: { theme: "light" }, classList: { toggle() {} } },
  querySelector: () => null,
  dispatchEvent() {}
}

const source = await readFile(new URL("../../app/javascript/controllers/theme_choice_controller.js", import.meta.url), "utf8")
const controllerSource = source.replace('import { Controller } from "@hotwired/stimulus"', "class Controller {}")
const { default: ThemeChoiceController } = await import(
  `data:text/javascript;base64,${Buffer.from(controllerSource).toString("base64")}`
)

for (const [locale, light, dark] of [
  ["en", "Activate light theme", "Activate dark theme"],
  ["pt-BR", "Ativar tema claro", "Ativar tema escuro"],
  ["es", "Activar tema claro", "Activar tema oscuro"]
]) {
  test(`updates translated labels when switching theme in ${locale}`, () => {
    preference = "light"
    document.documentElement.dataset.theme = "light"
    const attributes = {}
    const icon = {}
    const button = {
      dataset: { themeLightLabel: light, themeDarkLabel: dark },
      setAttribute: (name, value) => { attributes[name] = value },
      querySelector: () => icon
    }
    const controller = new ThemeChoiceController()
    controller.optionTargets = []
    controller.toggleTargets = [button]

    controller.sync()
    assert.equal(attributes["aria-label"], dark)
    assert.equal(attributes.title, dark)
    assert.equal(attributes["aria-pressed"], "false")
    controller.toggle()
    assert.equal(preference, "dark")
    assert.equal(attributes["aria-label"], light)
    assert.equal(attributes.title, light)
    assert.equal(attributes["aria-pressed"], "true")
    assert.equal(icon.textContent, "☀")
    controller.toggle()
    assert.equal(attributes["aria-label"], dark)
    assert.equal(preference, "light")
  })
}
