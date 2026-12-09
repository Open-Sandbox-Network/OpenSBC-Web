defmodule OpenSbc.Accounts.Application.RegenerateRecoveryCodes do
  @moduledoc false

  alias OpenSbc.Accounts.Application.{CheckCurrentPassword, RecordAuthEvent, TwoFactorRepository}
  alias OpenSbc.Accounts.Domain.{RecoveryCode, TotpSetting, Viewer}

  @spec call(Viewer.t(), term(), RecordAuthEvent.client()) ::
          {:ok, [String.t()]}
          | {:error,
             :rate_limited | :not_found | :not_enabled | {:invalid, [{atom(), String.t()}]}}
  def call(%Viewer{} = viewer, password, client) do
    with {:ok, _account} <- CheckCurrentPassword.call(viewer.id, password, :password),
         :ok <- ensure_enabled(viewer.id) do
      codes =
        RecoveryCode.set_from_bytes(:crypto.strong_rand_bytes(RecoveryCode.random_bytes_needed()))

      TwoFactorRepository.impl().replace_recovery_codes(
        viewer.id,
        Enum.map(codes, &RecoveryCode.digest/1)
      )

      RecordAuthEvent.call("recovery-codes-regenerated", :success, client,
        user_id: viewer.id,
        username: viewer.username
      )

      {:ok, codes}
    end
  end

  defp ensure_enabled(user_id) do
    case TwoFactorRepository.impl().fetch_totp(user_id) do
      {:ok, %TotpSetting{confirmed: true}} -> :ok
      _not_enabled -> {:error, :not_enabled}
    end
  end
end
