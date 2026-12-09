defmodule OpenSbc.Monitoring.Infrastructure.MonitorScheduler do
  @moduledoc false

  use GenServer

  require Logger

  alias OpenSbc.Monitoring.Application.{PruneSiteChecks, RunSiteChecks}

  @first_run_after_ms :timer.minutes(1)
  @interval_ms :timer.minutes(5)
  @prune_every_runs 12

  def start_link(options), do: GenServer.start_link(__MODULE__, options, name: __MODULE__)

  @impl true
  def init(_options) do
    Process.send_after(self(), :check, @first_run_after_ms)
    {:ok, %{runs: 0}}
  end

  @impl true
  def handle_info(:check, %{runs: runs} = state) do
    started = System.monotonic_time(:millisecond)
    check()
    if rem(runs, @prune_every_runs) == 0, do: prune()

    elapsed = System.monotonic_time(:millisecond) - started
    Process.send_after(self(), :check, max(@interval_ms - elapsed, 0))
    {:noreply, %{state | runs: runs + 1}}
  end

  def handle_info(_message, state), do: {:noreply, state}

  defp check do
    {:ok, %{checked: checked, down: down}} = RunSiteChecks.call(now(), &links/1)
    if checked > 0, do: Logger.info("Checked #{checked} sandbox websites; #{down} down.")
  rescue
    exception -> Logger.error("Website checks failed: #{Exception.message(exception)}")
  end

  defp prune do
    {:ok, deleted} = PruneSiteChecks.call(now())
    if deleted > 0, do: Logger.info("Removed #{deleted} website checks older than 90 days.")
  rescue
    exception -> Logger.error("Pruning website checks failed: #{Exception.message(exception)}")
  end

  defp links(slug) do
    base = Application.fetch_env!(:open_sbc, :public_url)
    slug = URI.encode(slug)
    %{page: base <> "/sandboxes/" <> slug, manage: base <> "/manage/" <> slug}
  end

  defp now, do: DateTime.utc_now() |> DateTime.truncate(:second)
end
