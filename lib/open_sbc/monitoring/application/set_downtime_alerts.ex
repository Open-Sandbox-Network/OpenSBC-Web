defmodule OpenSbc.Monitoring.Application.SetDowntimeAlerts do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Domain.Listings.ListingAccess
  alias OpenSbc.Monitoring.Application.MonitorRepository
  alias OpenSbc.Monitoring.Domain.SiteState

  @spec call(Viewer.t() | nil, String.t(), boolean()) ::
          {:ok, String.t()} | {:error, :not_found | :forbidden | :no_website}
  def call(%Viewer{} = viewer, slug, enabled) when is_boolean(enabled) do
    with {:ok, sandbox} <- FetchSandboxSummary.call(slug, viewer),
         :ok <- ListingAccess.authorize_manage(sandbox),
         url when is_binary(url) and url != "" <- sandbox.website_url || {:error, :no_website} do
      repository = MonitorRepository.impl()

      site =
        (repository.state(sandbox.id) || SiteState.new(sandbox.id, url))
        |> SiteState.for_url(url)

      :ok = repository.save_alerts(%{site | alerts_enabled: enabled})
      {:ok, sandbox.slug}
    end
  end

  def call(nil, _slug, _enabled), do: {:error, :forbidden}
end
