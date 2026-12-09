defmodule OpenSbc.Monitoring.Application.RunSiteChecks do
  @moduledoc false

  alias OpenSbc.Mail.Application.SendMessage
  alias OpenSbc.Mail.Domain.Message
  alias OpenSbc.Monitoring.Application.{MonitorRepository, SiteProber}
  alias OpenSbc.Monitoring.Domain.{Probe, SiteState}

  @probe_timeout_ms 10_000
  @task_timeout_ms 15_000
  @max_concurrency 16

  @spec call(DateTime.t(), (String.t() -> String.t())) ::
          {:ok, %{checked: non_neg_integer(), down: non_neg_integer()}}
  def call(%DateTime{} = now, page_url_for) when is_function(page_url_for, 1) do
    repository = MonitorRepository.impl()
    sites = repository.sites_to_check()
    states = repository.states(Enum.map(sites, & &1.sandbox_id))

    results =
      sites
      |> Task.async_stream(&{&1, SiteProber.impl().probe(&1.url, @probe_timeout_ms)},
        max_concurrency: @max_concurrency,
        timeout: @task_timeout_ms,
        on_timeout: :kill_task,
        ordered: true
      )
      |> Enum.zip(sites)
      |> Enum.map(fn
        {{:ok, {site, result}}, _site} -> {site, result}
        {{:exit, _reason}, site} -> {site, {:error, :timeout}}
      end)

    down =
      Enum.count(results, fn {site, result} ->
        current =
          states
          |> Map.get(site.sandbox_id, SiteState.new(site.sandbox_id, site.url))
          |> SiteState.for_url(site.url)

        record(repository, current, site, result, now, page_url_for) == :down
      end)

    {:ok, %{checked: length(results), down: down}}
  end

  defp record(repository, current, site, result, now, page_url_for) do
    outcome = Probe.outcome(result)
    {updated, transition} = SiteState.record(current, outcome, now)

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

    if transition && updated.alerts_enabled,
      do: alert(repository, site, transition, page_url_for.(site.slug))

    updated.state
  end

  defp alert(repository, site, transition, page_url) do
    case repository.alert_recipient(site.sandbox_id) do
      nil -> :ok
      recipient -> SendMessage.call(message(recipient, site, transition, page_url))
    end
  end

  defp message(recipient, site, :went_down, page_url) do
    %Message{
      to: recipient.email,
      subject: "#{site.name} looks down",
      text: """
      Hi #{recipient.username},

      #{site.url} has not responded to two checks in a row, so #{site.name} now shows as down on the OpenSBC Index.

      We check again every 5 minutes and will email you when it is back.

      #{page_url}

      You can turn these emails off on the manage page for #{site.name}.
      """
    }
  end

  defp message(recipient, site, :recovered, page_url) do
    %Message{
      to: recipient.email,
      subject: "#{site.name} is back up",
      text: """
      Hi #{recipient.username},

      #{site.url} is responding again, so #{site.name} shows as up on the OpenSBC Index.

      #{page_url}
      """
    }
  end

  defp status({:ok, %{status: status}}), do: status
  defp status(_result), do: nil

  defp response_ms({:ok, %{response_ms: ms}}), do: ms
  defp response_ms(_result), do: nil
end
