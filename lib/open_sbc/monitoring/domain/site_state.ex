defmodule OpenSbc.Monitoring.Domain.SiteState do
  @moduledoc false

  @failures_before_down 2
  @max_alerts 3
  @reminder_after_seconds %{1 => 3_600, 2 => 86_400}

  @enforce_keys [:sandbox_id, :url]
  defstruct [
    :sandbox_id,
    :url,
    :down_since,
    :changed_at,
    :last_checked_at,
    :pending_failure_at,
    :last_alert_at,
    :acknowledged_at,
    state: :unknown,
    consecutive_failures: 0,
    alerts_enabled: true,
    alerts_sent: 0
  ]

  @type state :: :unknown | :up | :down
  @type outcome :: :up | :down
  @type transition :: :went_down | :recovered | nil

  @type t :: %__MODULE__{
          sandbox_id: pos_integer(),
          url: String.t(),
          state: state(),
          consecutive_failures: non_neg_integer(),
          pending_failure_at: DateTime.t() | nil,
          down_since: DateTime.t() | nil,
          changed_at: DateTime.t() | nil,
          last_checked_at: DateTime.t() | nil,
          alerts_enabled: boolean(),
          alerts_sent: non_neg_integer(),
          last_alert_at: DateTime.t() | nil,
          acknowledged_at: DateTime.t() | nil
        }

  @spec new(pos_integer(), String.t()) :: t()
  def new(sandbox_id, url), do: %__MODULE__{sandbox_id: sandbox_id, url: url}

  @spec max_alerts() :: pos_integer()
  def max_alerts, do: @max_alerts

  @spec for_url(t(), String.t()) :: t()
  def for_url(%__MODULE__{url: url} = site, url), do: site

  def for_url(%__MODULE__{} = site, url),
    do: %{new(site.sandbox_id, url) | alerts_enabled: site.alerts_enabled}

  @spec record(t(), outcome(), DateTime.t()) :: {t(), transition()}
  def record(%__MODULE__{} = site, :up, now) do
    updated = %{
      site
      | state: :up,
        consecutive_failures: 0,
        pending_failure_at: nil,
        down_since: nil,
        last_checked_at: now,
        changed_at: if(site.state == :up, do: site.changed_at, else: now),
        alerts_sent: 0,
        last_alert_at: nil,
        acknowledged_at: nil
    }

    {updated, if(site.state == :down, do: :recovered)}
  end

  def record(%__MODULE__{} = site, :down, now) do
    failures = site.consecutive_failures + 1
    first_failure_at = site.pending_failure_at || now

    cond do
      site.state == :down ->
        {%{site | consecutive_failures: failures, last_checked_at: now}, nil}

      failures >= @failures_before_down ->
        updated = %{
          site
          | state: :down,
            consecutive_failures: failures,
            pending_failure_at: nil,
            down_since: first_failure_at,
            changed_at: now,
            last_checked_at: now,
            alerts_sent: if(site.state == :up, do: 0, else: @max_alerts),
            last_alert_at: nil,
            acknowledged_at: nil
        }

        {updated, if(site.state == :up, do: :went_down)}

      true ->
        {%{
           site
           | consecutive_failures: failures,
             pending_failure_at: first_failure_at,
             last_checked_at: now
         }, nil}
    end
  end

  @spec alert_due?(t(), DateTime.t()) :: boolean()
  def alert_due?(
        %__MODULE__{state: :down, alerts_enabled: true, acknowledged_at: nil} = site,
        now
      )
      when site.alerts_sent < @max_alerts do
    case site.alerts_sent do
      0 -> true
      sent -> DateTime.diff(now, site.last_alert_at) >= Map.fetch!(@reminder_after_seconds, sent)
    end
  end

  def alert_due?(%__MODULE__{}, _now), do: false

  @spec alerted(t(), DateTime.t()) :: t()
  def alerted(%__MODULE__{} = site, now),
    do: %{site | alerts_sent: site.alerts_sent + 1, last_alert_at: now}

  @spec acknowledge(t(), DateTime.t()) :: {:ok, t()} | {:error, :not_down}
  def acknowledge(%__MODULE__{state: :down} = site, now),
    do: {:ok, %{site | acknowledged_at: site.acknowledged_at || now}}

  def acknowledge(%__MODULE__{}, _now), do: {:error, :not_down}
end
