defmodule OpenSbc.Accounts.Application.StartTotpEnrolment do
  @moduledoc false

  alias OpenSbc.Accounts.Application.TwoFactorRepository
  alias OpenSbc.Accounts.Domain.{TotpCode, Viewer}
  alias OpenSbc.Protection.Application.CheckRate

  @limit 10
  @window_seconds 3600

  @spec call(Viewer.t()) :: :ok | {:error, :rate_limited | :already_enabled}
  def call(%Viewer{} = viewer) do
    with :ok <- CheckRate.call("totp-setup", viewer.id, @limit, @window_seconds) do
      secret = TotpCode.secret_from_bytes(:crypto.strong_rand_bytes(TotpCode.secret_bytes()))
      TwoFactorRepository.impl().start_totp_enrolment(viewer.id, secret)
    end
  end
end
