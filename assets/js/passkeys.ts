const csrfToken = document.querySelector<HTMLMetaElement>("meta[name='csrf-token']")?.content ?? ""

const fallbackMessage = "That did not work. Try again."
const verificationRequirements: readonly UserVerificationRequirement[] = [
  "required",
  "preferred",
  "discouraged",
]
const residentKeyRequirements: readonly ResidentKeyRequirement[] = [
  "required",
  "preferred",
  "discouraged",
]
const conveyancePreferences: readonly AttestationConveyancePreference[] = [
  "none",
  "indirect",
  "direct",
  "enterprise",
]
const knownTransports: readonly AuthenticatorTransport[] = [
  "ble",
  "hybrid",
  "internal",
  "nfc",
  "usb",
]

function toBase64Url(buffer: ArrayBuffer): string {
  let binary = ""
  for (const byte of new Uint8Array(buffer)) binary += String.fromCharCode(byte)
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "")
}

function fromBase64Url(value: string): ArrayBuffer {
  const base64 = value.replace(/-/g, "+").replace(/_/g, "/")
  const binary = atob(base64.padEnd(base64.length + ((4 - (base64.length % 4)) % 4), "="))
  const bytes = new Uint8Array(binary.length)
  for (let index = 0; index < binary.length; index += 1) bytes[index] = binary.charCodeAt(index)
  return bytes.buffer
}

function property(value: unknown, key: string): unknown {
  return typeof value === "object" && value !== null && key in value
    ? Reflect.get(value, key)
    : undefined
}

function text(value: unknown): string {
  if (typeof value !== "string") throw new TypeError("Expected text in the passkey options")
  return value
}

function number(value: unknown): number {
  if (typeof value !== "number") throw new TypeError("Expected a number in the passkey options")
  return value
}

function oneOf<Option extends string>(
  value: unknown,
  options: readonly Option[],
  fallback: Option,
): Option {
  return options.find((option) => option === value) ?? fallback
}

function isTransport(value: unknown): value is AuthenticatorTransport {
  return knownTransports.some((transport) => transport === value)
}

function descriptors(value: unknown): PublicKeyCredentialDescriptor[] {
  if (!Array.isArray(value)) return []
  return value.map((entry: unknown): PublicKeyCredentialDescriptor => {
    const transports = property(entry, "transports")
    return {
      type: "public-key",
      id: fromBase64Url(text(property(entry, "id"))),
      transports: Array.isArray(transports) ? transports.filter(isTransport) : [],
    }
  })
}

function parameters(value: unknown): PublicKeyCredentialParameters[] {
  if (!Array.isArray(value)) return []
  return value.map(
    (entry: unknown): PublicKeyCredentialParameters => ({
      type: "public-key",
      alg: number(property(entry, "alg")),
    }),
  )
}

function creationOptions(json: unknown): PublicKeyCredentialCreationOptions {
  const relyingParty = property(json, "rp")
  const user = property(json, "user")
  const selection = property(json, "authenticatorSelection")
  return {
    challenge: fromBase64Url(text(property(json, "challenge"))),
    rp: { id: text(property(relyingParty, "id")), name: text(property(relyingParty, "name")) },
    user: {
      id: fromBase64Url(text(property(user, "id"))),
      name: text(property(user, "name")),
      displayName: text(property(user, "displayName")),
    },
    pubKeyCredParams: parameters(property(json, "pubKeyCredParams")),
    timeout: number(property(json, "timeout")),
    attestation: oneOf(property(json, "attestation"), conveyancePreferences, "none"),
    authenticatorSelection: {
      residentKey: oneOf(property(selection, "residentKey"), residentKeyRequirements, "required"),
      requireResidentKey: property(selection, "requireResidentKey") === true,
      userVerification: oneOf(
        property(selection, "userVerification"),
        verificationRequirements,
        "preferred",
      ),
    },
    excludeCredentials: descriptors(property(json, "excludeCredentials")),
  }
}

function requestOptions(json: unknown): PublicKeyCredentialRequestOptions {
  return {
    challenge: fromBase64Url(text(property(json, "challenge"))),
    rpId: text(property(json, "rpId")),
    timeout: number(property(json, "timeout")),
    userVerification: oneOf(
      property(json, "userVerification"),
      verificationRequirements,
      "preferred",
    ),
    allowCredentials: descriptors(property(json, "allowCredentials")),
  }
}

function post(url: string, fields: Record<string, string>): Promise<Response> {
  return fetch(url, {
    method: "POST",
    headers: { accept: "application/json", "x-csrf-token": csrfToken },
    body: new URLSearchParams(fields),
    credentials: "same-origin",
    redirect: "manual",
  })
}

async function errorMessage(response: Response): Promise<string> {
  try {
    const message = property(await response.json(), "error")
    return typeof message === "string" ? message : fallbackMessage
  } catch {
    return fallbackMessage
  }
}

function failureMessage(error: unknown, cancelled: string): string {
  if (error instanceof DOMException && error.name === "NotAllowedError") return cancelled
  if (error instanceof DOMException && error.name === "InvalidStateError") {
    return "This device already holds a passkey for your account."
  }
  return fallbackMessage
}

function localDestination(value: string | undefined, fallback: string): URL {
  const origin = window.location.origin
  try {
    const destination = new URL(value ?? fallback, origin)
    return destination.origin === origin ? destination : new URL(fallback, origin)
  } catch {
    return new URL(fallback, origin)
  }
}

function goTo(destination: URL): void {
  const here = window.location
  if (destination.pathname === here.pathname && destination.search === here.search) {
    here.hash = destination.hash
    here.reload()
    return
  }
  here.assign(destination.pathname + destination.search + destination.hash)
}

function show(message: HTMLElement, content: string): void {
  message.textContent = content
  message.hidden = false
}

function clear(message: HTMLElement): void {
  message.textContent = ""
  message.hidden = true
}

interface AssertionFlow {
  optionsUrl: string
  submitUrl: string
  destination: string
  cancelled: string
}

async function serverLocation(response: Response): Promise<string | undefined> {
  if (response.type === "opaqueredirect") return undefined
  try {
    const location = property(await response.json(), "location")
    return typeof location === "string" ? location : undefined
  } catch {
    return undefined
  }
}

async function assert(
  button: HTMLButtonElement,
  message: HTMLElement,
  flow: AssertionFlow,
): Promise<void> {
  button.disabled = true
  clear(message)
  try {
    const optionsResponse = await post(flow.optionsUrl, {})
    if (!optionsResponse.ok) {
      show(message, await errorMessage(optionsResponse))
      return
    }

    const publicKey = requestOptions(property(await optionsResponse.json(), "publicKey"))
    const credential = await navigator.credentials.get({ publicKey })
    if (
      !(credential instanceof PublicKeyCredential) ||
      !(credential.response instanceof AuthenticatorAssertionResponse)
    ) {
      show(message, fallbackMessage)
      return
    }

    const response = credential.response
    const fields: Record<string, string> = {
      credential_id: toBase64Url(credential.rawId),
      client_data_json: toBase64Url(response.clientDataJSON),
      authenticator_data: toBase64Url(response.authenticatorData),
      signature: toBase64Url(response.signature),
    }
    if (response.userHandle) fields.user_handle = toBase64Url(response.userHandle)

    const result = await post(flow.submitUrl, fields)
    if (result.type === "opaqueredirect" || result.ok) {
      goTo(localDestination(await serverLocation(result), flow.destination))
      return
    }
    show(message, await errorMessage(result))
  } catch (error) {
    show(message, failureMessage(error, flow.cancelled))
  } finally {
    button.disabled = false
  }
}

async function register(
  button: HTMLButtonElement,
  nameInput: HTMLInputElement,
  message: HTMLElement,
  returnTo: string | undefined,
): Promise<void> {
  button.disabled = true
  clear(message)
  try {
    const optionsResponse = await post("/settings/passkeys/options", {})
    if (!optionsResponse.ok) {
      show(message, await errorMessage(optionsResponse))
      return
    }

    const publicKey = creationOptions(property(await optionsResponse.json(), "publicKey"))
    const credential = await navigator.credentials.create({ publicKey })
    if (
      !(credential instanceof PublicKeyCredential) ||
      !(credential.response instanceof AuthenticatorAttestationResponse)
    ) {
      show(message, fallbackMessage)
      return
    }

    const response = credential.response
    const transports = typeof response.getTransports === "function" ? response.getTransports() : []

    const result = await post("/settings/passkeys", {
      name: nameInput.value,
      client_data_json: toBase64Url(response.clientDataJSON),
      attestation_object: toBase64Url(response.attestationObject),
      transports: transports.join(","),
    })
    if (result.type === "opaqueredirect" || result.ok) {
      goTo(localDestination(returnTo, "/settings/security"))
      return
    }
    show(message, await errorMessage(result))
  } catch (error) {
    show(message, failureMessage(error, "Adding the passkey was cancelled."))
  } finally {
    button.disabled = false
  }
}

function setUpSignIn(container: HTMLElement): void {
  const button = container.querySelector<HTMLButtonElement>("[data-passkey-sign-in-button]")
  const message = container.querySelector<HTMLElement>("[data-passkey-message]")
  if (!button || !message) return
  container.hidden = false
  button.addEventListener("click", () =>
    assert(button, message, {
      optionsUrl: "/sign-in/passkey/options",
      submitUrl: "/sign-in/passkey",
      destination: localDestination(button.dataset.returnTo, "/").href,
      cancelled: "Signing in with a passkey was cancelled.",
    }),
  )
}

function setUpConfirmation(container: HTMLElement): void {
  const button = container.querySelector<HTMLButtonElement>("[data-passkey-confirm-button]")
  const message = container.querySelector<HTMLElement>("[data-passkey-message]")
  const optionsUrl = container.dataset.optionsUrl
  const submitUrl = container.dataset.submitUrl
  if (!button || !message || !optionsUrl || !submitUrl) return
  container.hidden = false
  button.addEventListener("click", () =>
    assert(button, message, {
      optionsUrl,
      submitUrl,
      destination: window.location.href,
      cancelled: "Confirming with a passkey was cancelled.",
    }),
  )
}

function setUpRegistration(container: HTMLElement): void {
  const button = container.querySelector<HTMLButtonElement>("[data-passkey-register-button]")
  const nameInput = container.querySelector<HTMLInputElement>("[data-passkey-name]")
  const message = container.querySelector<HTMLElement>("[data-passkey-message]")
  if (!button || !nameInput || !message) return
  container.hidden = false
  button.addEventListener("click", () =>
    register(button, nameInput, message, container.dataset.returnTo),
  )
}

function passkeysSupported(): boolean {
  return "PublicKeyCredential" in window && "credentials" in navigator
}

if (passkeysSupported()) {
  for (const note of document.querySelectorAll<HTMLElement>("[data-passkey-unsupported]")) {
    note.hidden = true
  }
  for (const container of document.querySelectorAll<HTMLElement>("[data-passkey-sign-in]")) {
    setUpSignIn(container)
  }
  for (const container of document.querySelectorAll<HTMLElement>("[data-passkey-register]")) {
    setUpRegistration(container)
  }
  for (const container of document.querySelectorAll<HTMLElement>("[data-passkey-confirm]")) {
    setUpConfirmation(container)
  }
}
