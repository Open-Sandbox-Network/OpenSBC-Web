defmodule OpenSbc.Accounts.Application.CompleteSecondFactor do
  @moduledoc false

  alias OpenSbc.Accounts.Application.{RecordAuthEvent, TwoFactorRepository}
  alias OpenSbc.Accounts.Domain.{PendingSignIn, RecoveryCode, TotpCode, TotpSetting}
  alias OpenSbc.Protection.Application.{CheckAttempts, ClearAttempts, RecordFailedAttempt}

  @limit 5
  @window_seconds 900

  @type input :: %{totp_code: term(), recovery_code: term()}

  @spec call(PendingSignIn.t(), input(), RecordAuthEvent.client()) ::
          {:ok, pos_integer()}
          | {:error,
             :expired | :rate_limited | :invalid_code | {:invalid, [{atom(), String.t()}]}}
  def call(%PendingSignIn{} = pending, input, client) do
    now = System.system_time(:second)

    with :ok <- ensure_live(pending, now),
         {:ok, setting} <- confirmed_setting(pending.user_id),
         {:ok, method} <-
           choose(TotpCode.normalize(input[:totp_code]), text(input[:recovery_code])),
         :ok <- limit(method, pending, client),
         :ok <- check(method, setting, pending, now, client) do
      ClearAttempts.call(bucket(method), pending.user_id)

      RecordAuthEvent.call("login", :success, client,
        reason: reason(method),
        user_id: pending.user_id,
        username: pending.username
      )

      {:ok, pending.user_id}
    end
  end

  defp ensure_live(pending, now) do
    if PendingSignIn.expired?(pending, now), do: {:error, :expired}, else: :ok
  end

  defp confirmed_setting(user_id) do
    case TwoFactorRepository.impl().fetch_totp(user_id) do
      {:ok, %TotpSetting{confirmed: true} = setting} -> {:ok, setting}
      _not_enabled -> {:error, :expired}
    end
  end

  defp choose("", ""),
    do: {:error, {:invalid, [totp_code: "Enter the code from your authenticator app."]}}

  defp choose("", recovery_code), do: {:ok, {:recovery_code, recovery_code}}
  defp choose(totp_code, _recovery_code), do: {:ok, {:totp, totp_code}}

  defp bucket({:totp, _code}), do: "totp"
  defp bucket({:recovery_code, _code}), do: "recovery-code"

  defp limit(method, pending, client) do
    case CheckAttempts.call(bucket(method), pending.user_id, @limit, @window_seconds) do
      :ok ->
        :ok

      {:error, :rate_limited} ->
        RecordAuthEvent.call("login-totp", :failure, client,
          reason: "rate-limited",
          user_id: pending.user_id,
          username: pending.username
        )

        {:error, :rate_limited}
    end
  end

  defp check({:totp, code} = method, setting, pending, now, client) do
    with {:ok, step} <- TotpCode.verify(setting.secret, code, now, setting.last_used_step),
         :ok <- TwoFactorRepository.impl().claim_totp_step(pending.user_id, step) do
      :ok
    else
      _rejected -> reject(method, "bad-code", pending, client)
    end
  end

  defp check({:recovery_code, code} = method, _setting, pending, _now, client) do
    case TwoFactorRepository.impl().use_recovery_code(pending.user_id, RecoveryCode.digest(code)) do
      :ok -> :ok
      {:error, :not_found} -> reject(method, "bad-recovery-code", pending, client)
    end
  end

  defp reject(method, reason, pending, client) do
    RecordFailedAttempt.call(bucket(method), pending.user_id, @limit, @window_seconds)

    RecordAuthEvent.call("login-totp", :failure, client,
      reason: reason,
      user_id: pending.user_id,
      username: pending.username
    )

    {:error, :invalid_code}
  end

  defp reason({:totp, _code}), do: "totp"
  defp reason({:recovery_code, _code}), do: "recovery-code"

  defp text(value) when is_binary(value) and byte_size(value) <= 64, do: String.trim(value)
  defp text(_value), do: ""
end
