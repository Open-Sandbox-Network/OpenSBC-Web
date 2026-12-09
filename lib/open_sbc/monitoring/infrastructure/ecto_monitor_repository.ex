defmodule OpenSbc.Monitoring.Infrastructure.EctoMonitorRepository do
  @moduledoc false

  @behaviour OpenSbc.Monitoring.Application.MonitorRepository

  import Ecto.Query

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Directory.Infrastructure.{OwnerRecord, SandboxRecord}
  alias OpenSbc.Monitoring.Domain.SiteState

  alias OpenSbc.Monitoring.Infrastructure.{
    SiteCheckDayRecord,
    SiteCheckRecord,
    SiteMonitorRecord,
    SiteOutageRecord
  }

  alias OpenSbc.Repo

  @states %{"unknown" => :unknown, "up" => :up, "down" => :down}

  @impl true
  def sites_to_check do
    from(s in SandboxRecord,
      where:
        s.published and is_nil(s.shut_down_on) and not is_nil(s.website_url) and
          s.website_url != "",
      order_by: s.id,
      select: %{sandbox_id: s.id, url: s.website_url, name: s.name, slug: s.slug}
    )
    |> Repo.all()
  end

  @impl true
  def states([]), do: %{}

  def states(sandbox_ids) do
    from(m in SiteMonitorRecord, where: m.sandbox_id in ^sandbox_ids)
    |> Repo.all()
    |> Map.new(&{&1.sandbox_id, to_state(&1)})
  end

  @impl true
  def state(sandbox_id) do
    case Repo.get(SiteMonitorRecord, sandbox_id) do
      nil -> nil
      record -> to_state(record)
    end
  end

  @impl true
  def published_state(sandbox_id) do
    from(s in SandboxRecord,
      where: s.id == ^sandbox_id and s.published,
      left_join: m in SiteMonitorRecord,
      on: m.sandbox_id == s.id,
      select: {s.id, m.state}
    )
    |> Repo.one()
    |> case do
      nil -> {:error, :not_found}
      {_id, state} -> {:ok, Map.get(@states, state, :unknown)}
    end
  end

  @impl true
  def record_check(%SiteState{} = site, check, transition) do
    {:ok, :ok} =
      Repo.transaction(fn ->
        upsert_monitor(site)

        Repo.insert!(%SiteCheckRecord{
          sandbox_id: site.sandbox_id,
          checked_at: check.checked_at,
          outcome: Atom.to_string(check.outcome),
          status: check.status,
          failure: check.failure,
          response_ms: check.response_ms
        })

        count_day(site.sandbox_id, DateTime.to_date(check.checked_at), check.outcome)
        track_outage(site, transition, check.checked_at)
        :ok
      end)

    :ok
  end

  @impl true
  def days(sandbox_id, %Date{} = from_day) do
    from(d in SiteCheckDayRecord,
      where: d.sandbox_id == ^sandbox_id and d.day >= ^from_day,
      select: %{day: d.day, checks: d.checks, up_checks: d.up_checks}
    )
    |> Repo.all()
  end

  @impl true
  def outages(sandbox_id, row_limit) do
    from(o in SiteOutageRecord,
      where: o.sandbox_id == ^sandbox_id,
      order_by: [desc: o.started_at],
      limit: ^row_limit,
      select: %{started_at: o.started_at, ended_at: o.ended_at}
    )
    |> Repo.all()
  end

  @impl true
  def save_state(%SiteState{} = site) do
    upsert_monitor(site)
    :ok
  end

  @impl true
  def prune_checks(%DateTime{} = before) do
    {deleted, _rows} = Repo.delete_all(from c in SiteCheckRecord, where: c.checked_at < ^before)
    deleted
  end

  @impl true
  def alert_recipient(sandbox_id) do
    from(o in OwnerRecord,
      join: u in UserRecord,
      on: u.id == o.user_id,
      where:
        o.sandbox_id == ^sandbox_id and o.active and not is_nil(u.email) and
          not is_nil(u.email_verified_at),
      select: %{email: u.email, username: u.username}
    )
    |> Repo.one()
  end

  defp upsert_monitor(%SiteState{} = site) do
    record = %SiteMonitorRecord{
      sandbox_id: site.sandbox_id,
      url: site.url,
      state: Atom.to_string(site.state),
      consecutive_failures: site.consecutive_failures,
      pending_failure_at: site.pending_failure_at,
      down_since: site.down_since,
      changed_at: site.changed_at,
      last_checked_at: site.last_checked_at,
      alerts_enabled: site.alerts_enabled,
      alerts_sent: site.alerts_sent,
      last_alert_at: site.last_alert_at,
      acknowledged_at: site.acknowledged_at
    }

    Repo.insert!(record, on_conflict: :replace_all, conflict_target: :sandbox_id)
  end

  defp count_day(sandbox_id, day, outcome) do
    up = if outcome == :up, do: 1, else: 0

    Repo.insert!(
      %SiteCheckDayRecord{sandbox_id: sandbox_id, day: day, checks: 1, up_checks: up},
      on_conflict: [inc: [checks: 1, up_checks: up]],
      conflict_target: [:sandbox_id, :day]
    )
  end

  defp track_outage(site, :went_down, _now),
    do: Repo.insert!(%SiteOutageRecord{sandbox_id: site.sandbox_id, started_at: site.down_since})

  defp track_outage(site, :recovered, now) do
    from(o in SiteOutageRecord, where: o.sandbox_id == ^site.sandbox_id and is_nil(o.ended_at))
    |> Repo.update_all(set: [ended_at: now])
  end

  defp track_outage(_site, nil, _now), do: :ok

  defp to_state(%SiteMonitorRecord{} = record) do
    %SiteState{
      sandbox_id: record.sandbox_id,
      url: record.url,
      state: Map.get(@states, record.state, :unknown),
      consecutive_failures: record.consecutive_failures,
      pending_failure_at: record.pending_failure_at,
      down_since: record.down_since,
      changed_at: record.changed_at,
      last_checked_at: record.last_checked_at,
      alerts_enabled: record.alerts_enabled,
      alerts_sent: record.alerts_sent,
      last_alert_at: record.last_alert_at,
      acknowledged_at: record.acknowledged_at
    }
  end
end
