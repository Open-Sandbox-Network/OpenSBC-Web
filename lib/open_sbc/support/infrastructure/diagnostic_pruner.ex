defmodule OpenSbc.Support.Infrastructure.DiagnosticPruner do
  @moduledoc false

  use GenServer
  require Logger

  alias OpenSbc.Support.Application.PruneDiagnostics

  @first_run_ms :timer.minutes(1)
  @interval_ms :timer.hours(1)

  def start_link(options), do: GenServer.start_link(__MODULE__, options, name: __MODULE__)

  @impl true
  def init(_options) do
    Process.send_after(self(), :prune, @first_run_ms)
    {:ok, %{}}
  end

  @impl true
  def handle_info(:prune, state) do
    case PruneDiagnostics.call(DateTime.utc_now(:second)) do
      {:ok, count} when count > 0 ->
        Logger.info("Removed #{count} expired support diagnostic events.")

      {:ok, _count} ->
        :ok

      {:error, reason} ->
        Logger.error("Pruning support diagnostic events failed: #{inspect(reason)}")
    end

    Process.send_after(self(), :prune, @interval_ms)
    {:noreply, state}
  end

  def handle_info(_message, state), do: {:noreply, state}
end
