defmodule OpenSbc.Monitoring.Application.FetchSiteStatus do
  @moduledoc false

  alias OpenSbc.Monitoring.Application.MonitorRepository
  alias OpenSbc.Monitoring.Domain.{SiteState, Uptime}

  @strip_days 90
  @recent_outages 5

  @type status :: %{
          state: SiteState.state(),
          since: DateTime.t() | nil,
          last_checked_at: DateTime.t() | nil,
          uptime: float() | nil,
          strip: [Uptime.strip_day()],
          outages: [MonitorRepository.outage()],
          alerts_enabled: boolean(),
          acknowledged: boolean()
        }

  @spec call(pos_integer(), Date.t()) :: status() | nil
  def call(sandbox_id, %Date{} = today) do
    repository = MonitorRepository.impl()

    case repository.state(sandbox_id) do
      %SiteState{last_checked_at: nil, alerts_enabled: alerts_enabled} ->
        empty(alerts_enabled, today)

      %SiteState{} = site ->
        days = repository.days(sandbox_id, Date.add(today, -(@strip_days - 1)))

        %{
          state: site.state,
          since: if(site.state == :down, do: site.down_since, else: site.changed_at),
          last_checked_at: site.last_checked_at,
          uptime: Uptime.ratio(days),
          strip: Uptime.strip(days, today, @strip_days),
          outages: repository.outages(sandbox_id, @recent_outages),
          alerts_enabled: site.alerts_enabled,
          acknowledged: site.acknowledged_at != nil
        }

      nil ->
        empty(true, today)
    end
  end

  defp empty(alerts_enabled, today) do
    %{
      state: :unknown,
      since: nil,
      last_checked_at: nil,
      uptime: nil,
      strip: Uptime.strip([], today, @strip_days),
      outages: [],
      alerts_enabled: alerts_enabled,
      acknowledged: false
    }
  end
end
