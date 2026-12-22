import assert from "node:assert/strict"
import { readFile } from "node:fs/promises"
import test from "node:test"

const source = await readFile(new URL("../../app/javascript/controllers/chat_controller.js", import.meta.url), "utf8")
const controllerSource = source.replace(
  'import { Controller } from "@hotwired/stimulus"',
  "class Controller {}"
)
const { default: ChatController } = await import(
  `data:text/javascript;base64,${Buffer.from(controllerSource).toString("base64")}`
)

class FakeElement {
  constructor(tagName) {
    this.tagName = tagName
    this.children = []
    this.parentElement = null
    this.className = ""
    this.classList = { add: (name) => { this.className += ` ${name}` } }
    this.style = {}
    this.scrollHeight = 24
    this.clientHeight = 20
    this.scrollTop = 0
    this.value = ""
    this.innerHTML = ""
  }

  set textContent(value) {
    this._textContent = value
    this.innerHTML = value.replaceAll("&", "&amp;").replaceAll("<", "&lt;").replaceAll(">", "&gt;")
  }

  get textContent() {
    return this._textContent || ""
  }

  append(...elements) {
    elements.forEach((element) => this.appendChild(element))
  }

  appendChild(element) {
    element.parentElement = this
    this.children.push(element)
    return element
  }

  remove() {
    if (!this.parentElement) return
    this.parentElement.children = this.parentElement.children.filter((child) => child !== this)
    this.parentElement = null
  }

  querySelector(selector) {
    if (this.className.includes(selector.slice(1))) return this
    for (const child of this.children) {
      const match = child.querySelector(selector)
      if (match) return match
    }
    return null
  }
}

const successResponse = (message) => {
  const chunks = [new TextEncoder().encode(`data: ${JSON.stringify({ message })}\n\n`)]

  return {
    ok: true,
    body: {
      getReader: () => ({
        read: async () => chunks.length ? { done: false, value: chunks.shift() } : { done: true }
      })
    }
  }
}

test("a rate-limited message does not remove earlier successful conversation bubbles", async () => {
  const originalFetch = globalThis.fetch
  const originalDocument = globalThis.document
  const originalRequestAnimationFrame = globalThis.requestAnimationFrame
  const responses = [
    successResponse("First answer"),
    { ok: false, status: 429, json: async () => ({ error: "Too many requests." }) }
  ]
  globalThis.fetch = async () => responses.shift()
  globalThis.document = { createElement: (tagName) => new FakeElement(tagName) }
  globalThis.requestAnimationFrame = (callback) => callback()

  try {
    const controller = new ChatController()
    controller.hasPromptTarget = true
    controller.hasObjectiveTarget = false
    controller.hasClientTarget = false
    controller.userLabelValue = "You"
    controller.assistantLabelValue = "Diet suggester"
    controller.promptTarget = new FakeElement("textarea")
    controller.conversationTarget = new FakeElement("section")

    controller.promptTarget.value = "First question"
    await controller.generateResponse({ preventDefault() {} })

    const successfulBubbles = [...controller.conversationTarget.children]
    assert.equal(successfulBubbles.length, 2)
    assert.match(successfulBubbles[0].className, /user/)
    assert.match(successfulBubbles[1].querySelector(".chat-markdown").innerHTML, /First answer/)

    controller.promptTarget.value = "Question blocked by rate limit"
    await controller.generateResponse({ preventDefault() {} })

    assert.equal(controller.conversationTarget.children.length, 3)
    assert.ok(successfulBubbles.every((bubble) => controller.conversationTarget.children.includes(bubble)))
    assert.match(controller.conversationTarget.children[2].querySelector(".chat-markdown").innerHTML, /Too many requests/)
    assert.equal(controller.promptTarget.value, "Question blocked by rate limit")
  } finally {
    globalThis.fetch = originalFetch
    globalThis.document = originalDocument
    globalThis.requestAnimationFrame = originalRequestAnimationFrame
  }
})
