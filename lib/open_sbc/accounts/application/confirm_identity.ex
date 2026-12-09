defmodule OpenSbc.Accounts.Application.ConfirmIdentity do
  @moduledoc false

  alias OpenSbc.Accounts.Application.{
    PasskeyRepository,
    PasskeyVerifier,
    RecordAuthEvent,
    TwoFactorRepository
  }

  alias OpenSbc.Accounts.Domain.{Passkey, PasskeyChallenge, TotpCode, TotpSetting, Viewer}
  alias OpenSbc.Protection.Application.{CheckAttempts, ClearAttempts, RecordFailedAttempt}

  @limit 5
  @window_seconds 900
  @bucket "confirm-identity"

  @type passkey_input :: %{
          credential_id: term(),
          client_data_json: term(),
          authenticator_data: term(),
          signature: term()
        }

  @type relying_party :: %{rp_id: String.t(), origin: String.t()}

  @spec with_code(Viewer.t(), term(), RecordAuthEvent.client()) ::
          :ok | {:error, :rate_limited | :invalid_code | :no_authenticator}
  def with_code(%Viewer{} = viewer, code, client) do
    now = System.system_time(:second)

    with {:ok, setting} <- confirmed_totp(viewer.id),
         :ok <- CheckAttempts.call(@bucket, viewer.id, @limit, @window_seconds),
         {:ok, step} <-
           TotpCode.verify(setting.secret, TotpCode.normalize(code), now, setting.last_used_step),
         :ok <- TwoFactorRepository.impl().claim_totp_step(viewer.id, step) do
      succeed(viewer, "totp", client)
    else
      {:error, reason} when reason in [:rate_limited, :no_authenticator] -> {:error, reason}
      _rejected -> fail(viewer, "bad-code", client, :invalid_code)
    end
  end

  @spec with_passkey(
          Viewer.t(),
          PasskeyChallenge.t() | nil,
          passkey_input(),
          relying_party(),
          RecordAuthEvent.client()
        ) :: :ok | {:error, :rate_limited | :expired | :rejected}
  def with_passkey(%Viewer{} = viewer, challenge, input, relying_party, client) do
    with :ok <- CheckAttempts.call(@bucket, viewer.id, @limit, @window_seconds),
         true <-
           PasskeyChallenge.usable?(challenge, :confirm, viewer.id, System.system_time(:second)) ||
             {:error, :expired},
         {:ok, assertion} <- decode(input),
         {:ok, %Passkey{user_id: user_id} = passkey} when user_id == viewer.id <-
           PasskeyRepository.impl().find_by_credential_id(assertion.credential_id),
         {:ok, %{sign_count: sign_count}} <-
           PasskeyVerifier.impl().verify_assertion(assertion, passkey, %{
             challenge: challenge.bytes,
             rp_id: relying_party.rp_id,
             origin: relying_party.origin
           }),
         false <- Passkey.counter_regressed?(passkey.sign_count, sign_count) do
      PasskeyRepository.impl().record_use(passkey.id, sign_count)
      succeed(viewer, "passkey", client)
    else
      {:error, reason} when reason in [:rate_limited, :expired] -> {:error, reason}
      _rejected -> fail(viewer, "bad-passkey", client, :rejected)
    end
  end

  defp confirmed_totp(user_id) do
    case TwoFactorRepository.impl().fetch_totp(user_id) do
      {:ok, %TotpSetting{confirmed: true} = setting} -> {:ok, setting}
      _not_enabled -> {:error, :no_authenticator}
    end
  end

  defp decode(input) do
    with {:ok, _raw_id} <- Passkey.decode_field(input[:credential_id], :credential_id),
         {:ok, client_data_json} <-
           Passkey.decode_field(input[:client_data_json], :client_data_json),
         {:ok, authenticator_data} <-
           Passkey.decode_field(input[:authenticator_data], :authenticator_data),
         {:ok, signature} <- Passkey.decode_field(input[:signature], :signature) do
      {:ok,
       %{
         credential_id: input[:credential_id],
         client_data_json: client_data_json,
         authenticator_data: authenticator_data,
         signature: signature
       }}
    end
  end

  defp succeed(viewer, method, client) do
    ClearAttempts.call(@bucket, viewer.id)

    RecordAuthEvent.call("confirm-identity", :success, client,
      reason: method,
      user_id: viewer.id,
      username: viewer.username
    )

    :ok
  end

  defp fail(viewer, reason, client, error) do
    RecordFailedAttempt.call(@bucket, viewer.id, @limit, @window_seconds)

    RecordAuthEvent.call("confirm-identity", :failure, client,
      reason: reason,
      user_id: viewer.id,
      username: viewer.username
    )

    {:error, error}
  end
end
