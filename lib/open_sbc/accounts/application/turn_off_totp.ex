defmodule OpenSbc.Accounts.Application.TurnOffTotp do
  @moduledoc false

  alias OpenSbc.Accounts.Application.{
    CheckCurrentPassword,
    RecordAuthEvent,
    SessionRevoker,
    TwoFactorRepository
  }

  alias OpenSbc.Accounts.Domain.{RecoveryCode, TotpCode, TotpSetting, Viewer}
  alias OpenSbc.Protection.Application.CheckRate

  @limit 5
  @window_seconds 900
  @code_rejected "Enter a current code from your app or an unused recovery code."

  @type input :: %{password: term(), code: term()}

  @spec call(Viewer.t(), input(), binary() | nil, RecordAuthEvent.client()) ::
          :ok
          | {:error,
             :rate_limited | :not_found | :not_enabled | {:invalid, [{atom(), String.t()}]}}
  def call(%Viewer{} = viewer, input, keep_session, client) do
    with {:ok, _account} <- CheckCurrentPassword.call(viewer.id, input[:password], :password),
         {:ok, setting} <- enabled_setting(viewer.id),
         :ok <- CheckRate.call("totp", viewer.id, @limit, @window_seconds),
         :ok <- check_code(setting, text(input[:code]), viewer, client) do
      TwoFactorRepository.impl().disable(viewer.id)
      SessionRevoker.impl().revoke_other_sessions(viewer.id, keep_session)

      RecordAuthEvent.call("totp-disabled", :success, client,
        user_id: viewer.id,
        username: viewer.username
      )
    end
  end

  defp enabled_setting(user_id) do
    case TwoFactorRepository.impl().fetch_totp(user_id) do
      {:ok, %TotpSetting{confirmed: true} = setting} -> {:ok, setting}
      _not_enabled -> {:error, :not_enabled}
    end
  end

  defp check_code(setting, code, viewer, client) do
    if accepted?(setting, code, viewer.id) do
      :ok
    else
      RecordAuthEvent.call("totp-disabled", :failure, client,
        reason: "bad-code",
        user_id: viewer.id,
        username: viewer.username
      )

      {:error, {:invalid, [code: @code_rejected]}}
    end
  end

  defp accepted?(_setting, "", _user_id), do: false

  defp accepted?(setting, code, user_id) do
    totp_code = TotpCode.normalize(code)

    if TotpCode.well_formed?(totp_code) do
      with {:ok, step} <-
             TotpCode.verify(
               setting.secret,
               totp_code,
               System.system_time(:second),
               setting.last_used_step
             ),
           :ok <- TwoFactorRepository.impl().claim_totp_step(user_id, step) do
        true
      else
        _rejected -> false
      end
    else
      TwoFactorRepository.impl().use_recovery_code(user_id, RecoveryCode.digest(code)) == :ok
    end
  end

  defp text(value) when is_binary(value) and byte_size(value) <= 64, do: String.trim(value)
  defp text(_value), do: ""
end
