defmodule OpenSbc.Site.Application.Admin.ShowDashboard do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Site.Application.Admin.DashboardCounter

  @spec call(Viewer.t() | nil) :: {:ok, DashboardCounter.counts()} | {:error, :forbidden}
  def call(viewer) do
    with :ok <- AccountPolicy.require_staff(viewer) do
      {:ok, DashboardCounter.impl().counts()}
    end
  end
end
