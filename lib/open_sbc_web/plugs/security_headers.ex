defmodule OpenSbcWeb.Plugs.SecurityHeaders do
  @moduledoc false

  import Phoenix.Controller, only: [put_secure_browser_headers: 2]

  @turnstile "https://challenges.cloudflare.com"
  @stripe_checkout "https://checkout.stripe.com"

  def init(options), do: options

  def call(conn, _options) do
    put_secure_browser_headers(conn, %{
      "content-security-policy" => content_security_policy(),
      "referrer-policy" => "strict-origin-when-cross-origin",
      "permissions-policy" => "camera=(), microphone=(), geolocation=(), payment=()",
      "cross-origin-opener-policy" => "same-origin"
    })
  end

  defp content_security_policy do
    Enum.join(
      [
        "default-src 'self'",
        "script-src 'self' #{@turnstile}",
        "style-src 'self'",
        "style-src-attr 'unsafe-inline'",
        "img-src 'self' data:",
        "font-src 'self'",
        "connect-src 'self'",
        "frame-src #{@turnstile}",
        "frame-ancestors 'none'",
        "form-action 'self' https://discord.com #{@stripe_checkout}",
        "base-uri 'self'",
        "object-src 'none'"
      ],
      "; "
    )
  end
end
