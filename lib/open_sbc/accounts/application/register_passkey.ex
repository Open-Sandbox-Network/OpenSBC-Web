defmodule OpenSbc.Accounts.Application.RegisterPasskey do
  @moduledoc false

  alias OpenSbc.Accounts.Application.{PasskeyRepository, PasskeyVerifier, RecordAuthEvent}
  alias OpenSbc.Accounts.Domain.{Passkey, PasskeyChallenge, Viewer}

  @type input :: %{
          name: term(),
          client_data_json: term(),
          attestation_object: term(),
          transports: term()
        }

  @type relying_party :: %{rp_id: String.t(), origin: String.t()}

  @spec call(
          Viewer.t(),
          PasskeyChallenge.t() | nil,
          input(),
          relying_party(),
          RecordAuthEvent.client()
        ) ::
          {:ok, Passkey.t()}
          | {:error, :expired | :limit_reached | :duplicate | {:rejected, String.t()}}
  def call(%Viewer{} = viewer, challenge, input, relying_party, client) do
    with :ok <- ensure_usable(challenge, viewer.id),
         {:ok, attestation} <- decode(input),
         {:ok, credential} <- verify(attestation, challenge, relying_party),
         {:ok, passkey} <- add(viewer.id, credential, input) do
      RecordAuthEvent.call("passkey-register", :success, client,
        user_id: viewer.id,
        username: viewer.username
      )

      {:ok, passkey}
    end
  end

  defp ensure_usable(challenge, user_id) do
    if PasskeyChallenge.usable?(challenge, :register, user_id, System.system_time(:second)),
      do: :ok,
      else: {:error, :expired}
  end

  defp decode(input) do
    with {:ok, client_data_json} <-
           Passkey.decode_field(input[:client_data_json], :client_data_json),
         {:ok, attestation_object} <-
           Passkey.decode_field(input[:attestation_object], :attestation_object) do
      {:ok, %{client_data_json: client_data_json, attestation_object: attestation_object}}
    else
      :error -> {:error, {:rejected, "invalid"}}
    end
  end

  defp verify(attestation, challenge, relying_party) do
    expected = %{
      challenge: challenge.bytes,
      rp_id: relying_party.rp_id,
      origin: relying_party.origin
    }

    case PasskeyVerifier.impl().verify_registration(attestation, expected) do
      {:ok, credential} ->
        if Passkey.credential_id_within_limit?(credential.credential_id),
          do: {:ok, credential},
          else: {:error, {:rejected, "credential-too-long"}}

      {:error, reason} ->
        {:error, {:rejected, reason}}
    end
  end

  defp add(user_id, credential, input) do
    new_passkey =
      Map.merge(credential, %{
        name: Passkey.clean_name(input[:name], Date.utc_today()),
        transports: Passkey.clean_transports(input[:transports])
      })

    PasskeyRepository.impl().add(user_id, new_passkey, Passkey.max_per_user())
  end
end
