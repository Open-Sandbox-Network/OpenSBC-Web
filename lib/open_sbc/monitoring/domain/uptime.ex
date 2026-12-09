defmodule OpenSbc.Monitoring.Domain.Uptime do
  @moduledoc false

  @type day :: %{day: Date.t(), checks: non_neg_integer(), up_checks: non_neg_integer()}
  @type strip_day :: %{day: Date.t(), ratio: float() | nil}

  @spec ratio([day()]) :: float() | nil
  def ratio(days) do
    {checks, up_checks} =
      Enum.reduce(days, {0, 0}, fn day, {checks, up} ->
        {checks + day.checks, up + day.up_checks}
      end)

    if checks == 0, do: nil, else: up_checks / checks
  end

  @spec strip([day()], Date.t(), pos_integer()) :: [strip_day()]
  def strip(days, today, length) do
    by_day = Map.new(days, &{&1.day, &1})

    for offset <- (length - 1)..0//-1 do
      day = Date.add(today, -offset)

      case Map.fetch(by_day, day) do
        {:ok, %{checks: checks, up_checks: up}} when checks > 0 -> %{day: day, ratio: up / checks}
        _no_checks -> %{day: day, ratio: nil}
      end
    end
  end
end
