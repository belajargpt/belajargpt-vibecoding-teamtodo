import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["button"]
  static values  = { url: String }

  async copy() {
    try {
      await navigator.clipboard.writeText(this.urlValue)
      this.flashCopied()
    } catch (_error) {
      this.fallbackCopy()
    }
  }

  flashCopied() {
    const original = this.buttonTarget.textContent
    this.buttonTarget.textContent = "✓ Copied"
    this.buttonTarget.disabled = true
    setTimeout(() => {
      this.buttonTarget.textContent = original
      this.buttonTarget.disabled = false
    }, 2000)
  }

  fallbackCopy() {
    const textarea = document.createElement("textarea")
    textarea.value = this.urlValue
    textarea.style.position = "fixed"
    textarea.style.opacity = "0"
    document.body.appendChild(textarea)
    textarea.select()
    try {
      document.execCommand("copy")
      this.flashCopied()
    } finally {
      document.body.removeChild(textarea)
    }
  }
}
