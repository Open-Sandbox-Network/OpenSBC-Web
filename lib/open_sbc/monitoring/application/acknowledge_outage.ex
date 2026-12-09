defmodule OpenSbc.Monitoring.Application.AcknowledgeOutage do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Domain.Listings.ListingAccess
  alias OpenSbc.Monitoring.Application.MonitorRepository
  alias OpenSbc.Monitoring.Domain.SiteState

  @spec call(Viewer.t() | nil, String.t(), DateTime.t()) ::
          {:ok, String.t()} | {:error, :not_found | :forbidden | :not_down}
  def call(%Viewer{} = viewer, slug, %DateTime{} = now) do
    repository = MonitorRepository.impl()

    with {:ok, sandbox} <- FetchSandboxSummary.call(slug, viewer),
         :ok <- ListingAccess.authorize_manage(sandbox),
         %SiteState{} = site <- repository.state(sandbox.id) || {:error, :not_down},
         {:ok, acknowledged} <- SiteState.acknowledge(site, now) do
      :ok = repository.save_state(acknowledged)
      {:ok, sandbox.slug}
    end
  end

  def call(nil, _slug, _now), do: {:error, :forbidden}
end
