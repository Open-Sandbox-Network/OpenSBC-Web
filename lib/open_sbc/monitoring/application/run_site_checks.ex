defmodule OpenSbc.Monitoring.Application.RunSiteChecks do
  @moduledoc false

  alias OpenSbc.Mail.Application.SendMessage
  alias OpenSbc.Mail.Domain.Message
  alias OpenSbc.Monitoring.Application.{MonitorRepository, SiteProber}
  alias OpenSbc.Monitoring.Domain.{Probe, SiteState}

  @probe_timeout_ms 10_000
  @task_timeout_ms 15_000
  @max_concurrency 16

  @type links :: %{page: String.t(), manage: String.t()}

  @spec call(DateTime.t(), (String.t() -> links())) ::
          {:ok, %{checked: non_neg_integer(), down: non_neg_integer()}}
  def call(%DateTime{} = now, links_for) when is_function(links_for, 1) do
    repository = MonitorRepository.impl()
    sites = repository.sites_to_check()
    states = repository.states(Enum.map(sites, & &1.sandbox_id))

    results =
      sites
      |> Task.async_stream(&SiteProber.impl().probe(&1.url, @probe_timeout_ms),
        max_concurrency: @max_concurrency,
        timeout: @task_timeout_ms,
        on_timeout: :kill_task,
        ordered: true
      )
      |> Enum.zip(sites)
      |> Enum.map(fn
        {{:ok, result}, site} -> {site, result}
        {{:exit, _reason}, site} -> {site, {:error, :timeout}}
      end)

    down =
      Enum.count(results, fn {site, result} ->
        current =
          states
          |> Map.get(site.sandbox_id, SiteState.new(site.sandbox_id, site.url))
          |> SiteState.for_url(site.url)

        record(repository, current, site, result, now, links_for) == :down
      end)

    {:ok, %{checked: length(results), down: down}}
  end

  defp record(repository, current, site, result, now, links_for) do
    outcome = Probe.outcome(result)
    {updated, transition} = SiteState.record(current, outcome, now)

    if transition == :recovered and current.alerts_sent > 0 and updated.alerts_enabled,
      do: notify(repository, site, &recovered_message(&1, site, links_for.(site.slug)))

    updated =
      if SiteState.alert_due?(updated, now) and
           notify(repository, site, &down_message(&1, site, updated, links_for.(site.slug))) ==
             :ok,
         do: SiteState.alerted(updated, now),
         else: updated

    :ok =
      repository.record_check(
        updated,
        %{
          checked_at: now,
          outcome: outcome,
          status: status(result),
          failure: Probe.failure_label(result),
          response_ms: response_ms(result)
        },
        transition
      )

    updated.state
  end

  defp notify(repository, site, build_message) do
    case repository.alert_recipient(site.sandbox_id) do
      nil -> :no_recipient
      recipient -> SendMessage.call(build_message.(recipient))
    end
  end

  defp down_message(recipient, site, %SiteState{alerts_sent: 0}, links) do
    %Message{
      to: recipient.email,
      subject: "#{site.name} looks down",
      text: """
      Hi #{recipient.username},

      #{site.url} has not responded to two checks in a row, so #{site.name} now shows as down on the OpenSBC Index.

      We will remind you up to #{SiteState.max_alerts() - 1} more times while it stays down. To stop the reminders for this outage, acknowledge it on your manage page:

      #{links.manage}
      """
    }
  end

  defp down_message(recipient, site, %SiteState{alerts_sent: sent} = state, links) do
    %Message{
      to: recipient.email,
      subject: "#{site.name} is still down",
      text: """
      Hi #{recipient.username},

      #{site.url} is still not responding. #{site.name} has shown as down on the OpenSBC Index since #{Calendar.strftime(state.down_since, "%-d %b %Y, %H:%M UTC")}.

      This is reminder #{sent} of #{SiteState.max_alerts() - 1}. To stop the reminders for this outage, acknowledge it on your manage page:

      #{links.manage}
      """
    }
  end

  defp recovered_message(recipient, site, links) do
    %Message{
      to: recipient.email,
      subject: "#{site.name} is back up",
      text: """
      Hi #{recipient.username},

      #{site.url} is responding again, so #{site.name} shows as up on the OpenSBC Index.

      #{links.page}
      """
    }
  end

  defp status({:ok, %{status: status}}), do: status
  defp status(_result), do: nil

  defp response_ms({:ok, %{response_ms: ms}}), do: ms
  defp response_ms(_result), do: nil
end
