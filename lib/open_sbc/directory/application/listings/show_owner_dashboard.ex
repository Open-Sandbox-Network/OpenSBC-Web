defmodule OpenSbc.Directory.Application.Listings.ShowOwnerDashboard do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.{FetchSandboxSummary, OwnerActivityLog}
  alias OpenSbc.Directory.Domain.Listings.ListingAccess
  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbc.Verification.Application.FetchVerificationStatus

  @recent_activity 10

  @type dashboard :: %{
          sandbox: SandboxSummary.t(),
          activity: [map()],
          verification: FetchVerificationStatus.status(),
          can_compose: boolean()
        }

  @spec call(Viewer.t() | nil, String.t() | pos_integer()) ::
          {:ok, dashboard()} | {:error, :not_found | :forbidden}
  def call(%Viewer{} = viewer, slug_or_id) do
    with {:ok, sandbox} <- FetchSandboxSummary.call(slug_or_id, viewer),
         :ok <- ListingAccess.authorize_manage(sandbox) do
      {:ok,
       %{
         sandbox: sandbox,
         activity: OwnerActivityLog.impl().recent(sandbox.id, @recent_activity),
         verification: FetchVerificationStatus.call(sandbox.id, sandbox.website_url),
         can_compose: ListingAccess.can_compose?(sandbox)
       }}
    end
  end

  def call(nil, _slug_or_id), do: {:error, :forbidden}
end
