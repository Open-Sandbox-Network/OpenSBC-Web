defmodule OpenSbc.Policies.Infrastructure.PolicyScheduler do
  @moduledoc false

  use GenServer

  require Logger

  alias OpenSbc.Policies.Application.ScanPolicies

  @first_run_after_ms :timer.minutes(15)
  @interval_ms :timer.hours(24)

  def start_link(options), do: GenServer.start_link(__MODULE__, options, name: __MODULE__)

  @impl true
  def init(_options) do
    Process.send_after(self(), :scan, @first_run_after_ms)
    {:ok, nil}
  end

  @impl true
  def handle_info(:scan, state) do
    scan()
    Process.send_after(self(), :scan, @interval_ms)
    {:noreply, state}
  end

  def handle_info(_message, state), do: {:noreply, state}

  defp scan do
    now = DateTime.utc_now() |> DateTime.truncate(:second)
    {:ok, %{scanned: scanned, changed: changed}} = ScanPolicies.call(now)
    Logger.info("Checked #{scanned} sandbox policies; #{changed} changed.")
  rescue
    exception -> Logger.error("Policy scan failed: #{Exception.message(exception)}")
  end
end
