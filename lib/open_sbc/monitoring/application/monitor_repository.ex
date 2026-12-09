defmodule OpenSbc.Monitoring.Application.MonitorRepository do
  @moduledoc false

  alias OpenSbc.Monitoring.Domain.{SiteState, Uptime}

  @type site :: %{sandbox_id: pos_integer(), url: String.t(), name: String.t(), slug: String.t()}

  @type check :: %{
          checked_at: DateTime.t(),
          outcome: :up | :down,
          status: pos_integer() | nil,
          failure: String.t() | nil,
          response_ms: non_neg_integer() | nil
        }

  @type outage :: %{started_at: DateTime.t(), ended_at: DateTime.t() | nil}
  @type recipient :: %{email: String.t(), username: String.t()}

  @callback sites_to_check() :: [site()]
  @callback states([pos_integer()]) :: %{pos_integer() => SiteState.t()}
  @callback state(pos_integer()) :: SiteState.t() | nil
  @callback published_state(pos_integer()) :: {:ok, SiteState.state()} | {:error, :not_found}
  @callback record_check(SiteState.t(), check(), SiteState.transition()) :: :ok
  @callback days(pos_integer(), Date.t()) :: [Uptime.day()]
  @callback outages(pos_integer(), pos_integer()) :: [outage()]
  @callback save_alerts(SiteState.t()) :: :ok
  @callback prune_checks(DateTime.t()) :: non_neg_integer()
  @callback alert_recipient(pos_integer()) :: recipient() | nil

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
