import { Socket } from "phoenix"
import { LiveSocket } from "phoenix_live_view"

const csrfToken = document.querySelector<HTMLMetaElement>("meta[name='csrf-token']")?.content ?? ""

const liveSocket = new LiveSocket("/live", Socket, {
  longPollFallbackMs: 2500,
  params: { _csrf_token: csrfToken },
})

const root = document.documentElement

window.addEventListener("phx:page-loading-start", () => {
  root.dataset.loading = "true"
})

window.addEventListener("phx:page-loading-stop", () => {
  delete root.dataset.loading
})

liveSocket.connect()
