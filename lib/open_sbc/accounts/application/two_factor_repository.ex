defmodule OpenSbc.Accounts.Application.TwoFactorRepository do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.TotpSetting

  @callback fetch_totp(user_id :: pos_integer()) :: {:ok, TotpSetting.t()} | {:error, :not_found}
  @callback start_totp_enrolment(user_id :: pos_integer(), secret :: String.t()) ::
              :ok | {:error, :already_enabled}
  @callback confirm_totp(
              user_id :: pos_integer(),
              step :: integer(),
              recovery_code_digests :: [String.t()]
            ) :: :ok | {:error, :not_found}
  @callback claim_totp_step(user_id :: pos_integer(), step :: integer()) ::
              :ok | {:error, :replayed}
  @callback disable(user_id :: pos_integer()) :: :ok
  @callback replace_recovery_codes(user_id :: pos_integer(), digests :: [String.t()]) :: :ok
  @callback use_recovery_code(user_id :: pos_integer(), digest :: String.t()) ::
              :ok | {:error, :not_found}
  @callback count_recovery_codes(user_id :: pos_integer()) :: non_neg_integer()

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
