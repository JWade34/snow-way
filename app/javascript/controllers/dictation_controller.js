import { Controller } from "@hotwired/stimulus"

// Admin: a voice-to-text ramble goes in, a clean take and tips come back into the form. Nothing saves until Save.
export default class extends Controller {
  static targets = ["notes", "take", "tips", "button", "status"]
  static values = { url: String }

  async tidy() {
    const notes = this.notesTarget.value.trim()
    if (!notes) { this.statusTarget.textContent = "Talk or type your notes first."; return }
    this.buttonTarget.disabled = true
    this.statusTarget.textContent = "Cleaning up…"
    try {
      const res = await fetch(this.urlValue, {
        method: "POST",
        headers: { "Content-Type": "application/json", Accept: "application/json", "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content || "" },
        body: JSON.stringify({ notes })
      })
      const data = await res.json()
      if (!res.ok) throw new Error(data.error || "Clean-up failed.")
      this.takeTarget.value = data.take
      this.tipsTarget.value = data.tips
      this.statusTarget.textContent = "Done. Read it over, fix anything that's off, then Save."
      this.takeTarget.scrollIntoView({ behavior: "smooth", block: "center" })
    } catch (e) {
      this.statusTarget.textContent = e.message
    } finally {
      this.buttonTarget.disabled = false
    }
  }
}
