defmodule OpenSbc.Accounts.Application.StartPasskeyConfirmation do
  @moduledoc false

  alias OpenSbc.Accounts.Application.{PasskeyRepository, RecordAuthEvent}
  alias OpenSbc.Accounts.Domain.{PasskeyChallenge, Viewer}
  alias OpenSbc.Protection.Application.CheckRate

  @limit 30
  @window_seconds 900
  @timeout_milliseconds 120_000

  @spec call(Viewer.t(), String.t(), RecordAuthEvent.client()) ::
          {:ok, %{challenge: PasskeyChallenge.t(), options: map()}}
          | {:error, :rate_limited | :no_passkey}
  def call(%Viewer{id: user_id}, rp_id, client) do
    with :ok <- CheckRate.call("webauthn-ip", client.ip, @limit, @window_seconds),
         [_first | _rest] = passkeys <- PasskeyRepository.impl().list(user_id) do
      challenge =
        PasskeyChallenge.new(
          :crypto.strong_rand_bytes(32),
          :confirm,
          user_id,
          System.system_time(:second)
        )

      options = %{
        challenge: PasskeyChallenge.encoded(challenge),
        rpId: rp_id,
        timeout: @timeout_milliseconds,
        userVerification: "required",
        allowCredentials:
          Enum.map(
            passkeys,
            &%{type: "public-key", id: &1.credential_id, transports: &1.transports}
          )
      }

      {:ok, %{challenge: challenge, options: options}}
    else
      [] -> {:error, :no_passkey}
      {:error, :rate_limited} -> {:error, :rate_limited}
    end
  end
end
