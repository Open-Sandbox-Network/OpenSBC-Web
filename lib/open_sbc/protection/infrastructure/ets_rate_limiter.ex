defmodule OpenSbc.Protection.Infrastructure.EtsRateLimiter do
  @moduledoc false

  @behaviour OpenSbc.Protection.Application.RateLimiter

  use GenServer

  @table __MODULE__
  @sweep_every_ms 60_000
  @max_entries 200_000

  def start_link(_options), do: GenServer.start_link(__MODULE__, nil, name: __MODULE__)

  @impl OpenSbc.Protection.Application.RateLimiter
  def hit(bucket, key, limit, window_seconds) do
    now = System.system_time(:second)
    window = div(now, window_seconds)
    entry = {bucket, key, window}

    count =
      if :ets.info(@table, :size) >= @max_entries and not :ets.member(@table, entry) do
        limit + 1
      else
        :ets.update_counter(@table, entry, {2, 1}, {entry, 0, (window + 1) * window_seconds})
      end

    if count > limit, do: {:error, :rate_limited}, else: :ok
  end

  @impl OpenSbc.Protection.Application.RateLimiter
  def within?(bucket, key, limit, window_seconds) do
    window = div(System.system_time(:second), window_seconds)

    case :ets.lookup(@table, {bucket, key, window}) do
      [{_entry, count, _expires}] -> count < limit
      [] -> true
    end
  end

  @impl OpenSbc.Protection.Application.RateLimiter
  def reset(bucket, key) do
    :ets.match_delete(@table, {{bucket, key, :_}, :_, :_})
    :ok
  end

  @impl GenServer
  def init(nil) do
    :ets.new(@table, [
      :named_table,
      :public,
      :set,
      write_concurrency: true,
      read_concurrency: true
    ])

    schedule_sweep()
    {:ok, nil}
  end

  @impl GenServer
  def handle_info(:sweep, state) do
    now = System.system_time(:second)
    :ets.select_delete(@table, [{{:_, :_, :"$1"}, [{:<, :"$1", now}], [true]}])
    schedule_sweep()
    {:noreply, state}
  end

  defp schedule_sweep, do: Process.send_after(self(), :sweep, @sweep_every_ms)
end
