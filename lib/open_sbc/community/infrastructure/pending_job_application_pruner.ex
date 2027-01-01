defmodule OpenSbc.Community.Infrastructure.PendingJobApplicationPruner do
  @moduledoc false

  use GenServer
  require Logger

  alias OpenSbc.Community.Application.JobApplicationRepository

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
    count =
      JobApplicationRepository.impl().prune_pending(DateTime.utc_now(:second))

    if count > 0, do: Logger.info("Removed #{count} expired pending job applications.")
    Process.send_after(self(), :prune, @interval_ms)
    {:noreply, state}
  end

  def handle_info(_message, state), do: {:noreply, state}
end
