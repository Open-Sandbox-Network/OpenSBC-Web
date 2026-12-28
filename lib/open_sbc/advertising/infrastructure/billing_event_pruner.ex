defmodule OpenSbc.Advertising.Infrastructure.BillingEventPruner do
  @moduledoc false

  use GenServer
  require Logger

  alias OpenSbc.Advertising.Application.AdvertiserWallet

  @first_run_ms :timer.minutes(1)
  @interval_ms :timer.hours(24)

  def start_link(options), do: GenServer.start_link(__MODULE__, options, name: __MODULE__)

  @impl true
  def init(_options) do
    Process.send_after(self(), :prune, @first_run_ms)
    {:ok, %{}}
  end

  @impl true
  def handle_info(:prune, state) do
    count = AdvertiserWallet.prune_expired_events(Date.utc_today())
    if count > 0, do: Logger.info("Removed #{count} expired advertising visitor hashes.")

    Process.send_after(self(), :prune, @interval_ms)
    {:noreply, state}
  end

  def handle_info(_message, state), do: {:noreply, state}
end
