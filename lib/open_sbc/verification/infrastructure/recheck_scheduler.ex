defmodule OpenSbc.Verification.Infrastructure.RecheckScheduler do
  @moduledoc false

  use GenServer

  require Logger

  alias OpenSbc.Verification.Application.RecheckDueVerifications

  @first_run_after_ms :timer.minutes(5)
  @interval_ms :timer.hours(1)

  def start_link(options), do: GenServer.start_link(__MODULE__, options, name: __MODULE__)

  @impl true
  def init(_options) do
    Process.send_after(self(), :recheck, @first_run_after_ms)
    {:ok, nil}
  end

  @impl true
  def handle_info(:recheck, state) do
    recheck()
    Process.send_after(self(), :recheck, @interval_ms)
    {:noreply, state}
  end

  def handle_info(_message, state), do: {:noreply, state}

  defp recheck do
    case RecheckDueVerifications.call(DateTime.utc_now() |> DateTime.truncate(:second)) do
      {:ok, %{checked: 0}} ->
        :ok

      {:ok, %{checked: checked, failed: 0}} ->
        Logger.info("Rechecked #{checked} domain verifications.")

      {:ok, %{checked: checked, failed: failed}} ->
        Logger.warning(
          "Rechecked #{checked} domain verifications; #{failed} could not be checked."
        )
    end
  rescue
    exception ->
      Logger.error("Domain verification recheck failed: #{Exception.message(exception)}")
  end
end
