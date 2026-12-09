defmodule OpenSbc.Accounts.Application.SignInWithPasskey do
  @moduledoc false

  alias OpenSbc.Accounts.Application.{PasskeyRepository, PasskeyVerifier, RecordAuthEvent}
  alias OpenSbc.Accounts.Domain.{Passkey, PasskeyChallenge}
  alias OpenSbc.Protection.Application.CheckRate

  @limit 60
  @window_seconds 900

  @type input :: %{
          credential_id: term(),
          client_data_json: term(),
          authenticator_data: term(),
          signature: term(),
          user_handle: term()
        }

  @type relying_party :: %{rp_id: String.t(), origin: String.t()}

  @spec call(PasskeyChallenge.t() | nil, input(), relying_party(), RecordAuthEvent.client()) ::
          {:ok, pos_integer()} | {:error, :rate_limited | :expired | :rejected}
  def call(challenge, input, relying_party, client) do
    with :ok <- CheckRate.call("webauthn-ip", client.ip, @limit, @window_seconds),
         :ok <- ensure_usable(challenge),
         {:ok, assertion, user_handle} <- decode(input),
         {:ok, passkey} <- find(assertion.credential_id),
         :ok <- check_handle(user_handle, passkey),
         {:ok, sign_count} <- verify(assertion, passkey, challenge, relying_party),
         :ok <- check_counter(passkey, sign_count) do
      PasskeyRepository.impl().record_use(passkey.id, sign_count)
      RecordAuthEvent.call("login", :success, client, reason: "passkey", user_id: passkey.user_id)
      {:ok, passkey.user_id}
    else
      {:error, {:rejected, reason, user_id}} ->
        RecordAuthEvent.call("login-passkey", :failure, client, reason: reason, user_id: user_id)
        {:error, :rejected}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp ensure_usable(challenge) do
    if PasskeyChallenge.usable?(challenge, :sign_in, nil, System.system_time(:second)),
      do: :ok,
      else: {:error, :expired}
  end

  defp decode(input) do
    with {:ok, _raw_id} <- Passkey.decode_field(input[:credential_id], :credential_id),
         {:ok, client_data_json} <-
           Passkey.decode_field(input[:client_data_json], :client_data_json),
         {:ok, authenticator_data} <-
           Passkey.decode_field(input[:authenticator_data], :authenticator_data),
         {:ok, signature} <- Passkey.decode_field(input[:signature], :signature),
         {:ok, user_handle} <- optional_handle(input[:user_handle]) do
      assertion = %{
        credential_id: input[:credential_id],
        client_data_json: client_data_json,
        authenticator_data: authenticator_data,
        signature: signature
      }

      {:ok, assertion, user_handle}
    else
      _invalid -> {:error, {:rejected, "invalid", nil}}
    end
  end

  defp optional_handle(value) when value in [nil, ""], do: {:ok, nil}
  defp optional_handle(value), do: Passkey.decode_field(value, :user_handle)

  defp find(credential_id) do
    case PasskeyRepository.impl().find_by_credential_id(credential_id) do
      {:ok, passkey} -> {:ok, passkey}
      {:error, :not_found} -> {:error, {:rejected, "unknown-credential", nil}}
    end
  end

  defp check_handle(user_handle, passkey) do
    if Passkey.handle_belongs_to?(user_handle, passkey.user_id),
      do: :ok,
      else: {:error, {:rejected, "handle-mismatch", passkey.user_id}}
  end

  defp verify(assertion, passkey, challenge, relying_party) do
    expected = %{
      challenge: challenge.bytes,
      rp_id: relying_party.rp_id,
      origin: relying_party.origin
    }

    case PasskeyVerifier.impl().verify_assertion(assertion, passkey, expected) do
      {:ok, %{sign_count: sign_count}} -> {:ok, sign_count}
      {:error, reason} -> {:error, {:rejected, reason, passkey.user_id}}
    end
  end

  defp check_counter(passkey, sign_count) do
    if Passkey.counter_regressed?(passkey.sign_count, sign_count),
      do: {:error, {:rejected, "sign-count-regression", passkey.user_id}},
      else: :ok
  end
end
