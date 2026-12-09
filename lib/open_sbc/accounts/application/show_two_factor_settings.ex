defmodule OpenSbc.Accounts.Application.ShowTwoFactorSettings do
  @moduledoc false

  alias OpenSbc.Accounts.Application.TwoFactorRepository
  alias OpenSbc.Accounts.Domain.{TotpCode, TotpSetting, Viewer}

  @type enrolment :: %{otpauth_uri: String.t(), setup_key: String.t()}

  @spec call(Viewer.t()) ::
          {:ok, {:enrolling, enrolment()} | {:enabled, non_neg_integer()}}
          | {:error, :not_started}
  def call(%Viewer{} = viewer) do
    case TwoFactorRepository.impl().fetch_totp(viewer.id) do
      {:ok, %TotpSetting{confirmed: true}} ->
        {:ok, {:enabled, TwoFactorRepository.impl().count_recovery_codes(viewer.id)}}

      {:ok, %TotpSetting{secret: secret}} ->
        {:ok,
         {:enrolling,
          %{
            otpauth_uri: TotpCode.otpauth_uri(viewer.username, secret),
            setup_key: TotpCode.display_secret(secret)
          }}}

      {:error, :not_found} ->
        {:error, :not_started}
    end
  end
end
