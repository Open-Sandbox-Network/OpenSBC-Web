defmodule OpenSbc.Accounts.Application.StartPasskeySignIn do
  @moduledoc false

  alias OpenSbc.Accounts.Application.RecordAuthEvent
  alias OpenSbc.Accounts.Domain.PasskeyChallenge
  alias OpenSbc.Protection.Application.CheckRate

  @limit 60
  @window_seconds 900
  @timeout_milliseconds 120_000

  @spec call(String.t(), RecordAuthEvent.client()) ::
          {:ok, %{challenge: PasskeyChallenge.t(), options: map()}} | {:error, :rate_limited}
  def call(rp_id, client) do
    with :ok <- CheckRate.call("webauthn-ip", client.ip, @limit, @window_seconds) do
      challenge =
        PasskeyChallenge.new(
          :crypto.strong_rand_bytes(32),
          :sign_in,
          nil,
          System.system_time(:second)
        )

      options = %{
        challenge: PasskeyChallenge.encoded(challenge),
        rpId: rp_id,
        timeout: @timeout_milliseconds,
        userVerification: "preferred",
        allowCredentials: []
      }

      {:ok, %{challenge: challenge, options: options}}
    end
  end
end
