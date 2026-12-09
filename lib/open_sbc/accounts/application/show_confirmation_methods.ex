defmodule OpenSbc.Accounts.Application.ShowConfirmationMethods do
  @moduledoc false

  alias OpenSbc.Accounts.Application.{PasskeyRepository, TwoFactorRepository}
  alias OpenSbc.Accounts.Domain.{TotpSetting, Viewer}

  @type methods :: %{passkey: boolean(), totp: boolean()}

  @spec call(Viewer.t()) :: methods()
  def call(%Viewer{id: user_id}) do
    %{
      passkey: PasskeyRepository.impl().list(user_id) != [],
      totp:
        match?(
          {:ok, %TotpSetting{confirmed: true}},
          TwoFactorRepository.impl().fetch_totp(user_id)
        )
    }
  end

  @spec any?(methods()) :: boolean()
  def any?(%{passkey: passkey, totp: totp}), do: passkey or totp
end
