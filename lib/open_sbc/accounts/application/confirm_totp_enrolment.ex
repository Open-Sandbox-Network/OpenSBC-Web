defmodule OpenSbc.Accounts.Application.ConfirmTotpEnrolment do
  @moduledoc false

  alias OpenSbc.Accounts.Application.{RecordAuthEvent, SessionRevoker, TwoFactorRepository}
  alias OpenSbc.Accounts.Domain.{RecoveryCode, TotpCode, TotpSetting, Viewer}
  alias OpenSbc.Protection.Application.CheckRate

  @limit 5
  @window_seconds 900

  @spec call(Viewer.t(), term(), binary() | nil, RecordAuthEvent.client()) ::
          {:ok, [String.t()]}
          | {:error, :rate_limited | :not_started | :already_enabled | :invalid_code}
  def call(%Viewer{} = viewer, code_input, keep_session, client) do
    code = TotpCode.normalize(code_input)

    with :ok <- CheckRate.call("totp", viewer.id, @limit, @window_seconds),
         {:ok, setting} <- unconfirmed_setting(viewer.id),
         {:ok, step} <- verify(setting, code, viewer, client),
         codes =
           RecoveryCode.set_from_bytes(
             :crypto.strong_rand_bytes(RecoveryCode.random_bytes_needed())
           ),
         :ok <- confirm(viewer.id, step, codes) do
      SessionRevoker.impl().revoke_other_sessions(viewer.id, keep_session)

      RecordAuthEvent.call("totp-enabled", :success, client,
        user_id: viewer.id,
        username: viewer.username
      )

      {:ok, codes}
    end
  end

  defp unconfirmed_setting(user_id) do
    case TwoFactorRepository.impl().fetch_totp(user_id) do
      {:ok, %TotpSetting{confirmed: true}} -> {:error, :already_enabled}
      {:ok, %TotpSetting{} = setting} -> {:ok, setting}
      {:error, :not_found} -> {:error, :not_started}
    end
  end

  defp verify(setting, code, viewer, client) do
    case TotpCode.verify(setting.secret, code, System.system_time(:second), nil) do
      {:ok, step} ->
        {:ok, step}

      :error ->
        RecordAuthEvent.call("totp-enrol", :failure, client,
          reason: "bad-code",
          user_id: viewer.id,
          username: viewer.username
        )

        {:error, :invalid_code}
    end
  end

  defp confirm(user_id, step, codes) do
    case TwoFactorRepository.impl().confirm_totp(
           user_id,
           step,
           Enum.map(codes, &RecoveryCode.digest/1)
         ) do
      :ok -> :ok
      {:error, :not_found} -> {:error, :not_started}
    end
  end
end
