defmodule OpenSbc.Accounts.Application.StartPasskeyRegistration do
  @moduledoc false

  alias OpenSbc.Accounts.Application.{PasskeyRepository, RecordAuthEvent}
  alias OpenSbc.Accounts.Domain.{Passkey, PasskeyChallenge, Viewer}
  alias OpenSbc.Protection.Application.CheckRate

  @limit 60
  @window_seconds 900
  @timeout_milliseconds 120_000
  @relying_party_name "OpenSBC"

  @spec call(Viewer.t(), String.t(), RecordAuthEvent.client()) ::
          {:ok, %{challenge: PasskeyChallenge.t(), options: map()}}
          | {:error, :rate_limited | :limit_reached}
  def call(%Viewer{} = viewer, rp_id, client) do
    with :ok <- CheckRate.call("webauthn-ip", client.ip, @limit, @window_seconds),
         passkeys = PasskeyRepository.impl().list(viewer.id),
         :ok <- ensure_room(passkeys) do
      challenge =
        PasskeyChallenge.new(
          :crypto.strong_rand_bytes(32),
          :register,
          viewer.id,
          System.system_time(:second)
        )

      {:ok, %{challenge: challenge, options: options(viewer, rp_id, challenge, passkeys)}}
    end
  end

  defp ensure_room(passkeys) do
    if length(passkeys) < Passkey.max_per_user(), do: :ok, else: {:error, :limit_reached}
  end

  defp options(viewer, rp_id, challenge, passkeys) do
    %{
      challenge: PasskeyChallenge.encoded(challenge),
      rp: %{id: rp_id, name: @relying_party_name},
      user: %{
        id: Base.url_encode64(Passkey.user_handle(viewer.id), padding: false),
        name: viewer.username,
        displayName: Viewer.name(viewer)
      },
      pubKeyCredParams: Enum.map(Passkey.allowed_algorithms(), &%{type: "public-key", alg: &1}),
      timeout: @timeout_milliseconds,
      attestation: "none",
      authenticatorSelection: %{
        residentKey: "required",
        requireResidentKey: true,
        userVerification: "preferred"
      },
      excludeCredentials:
        Enum.map(
          passkeys,
          &%{type: "public-key", id: &1.credential_id, transports: &1.transports}
        )
    }
  end
end
