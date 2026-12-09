defmodule OpenSbc.Policies.Domain.TextDiff do
  @moduledoc false

  @type change :: {:same | :added | :removed, [String.t()]}

  @spec lines(String.t(), String.t()) :: [change()]
  def lines(before, current) do
    before
    |> String.split("\n")
    |> List.myers_difference(String.split(current, "\n"))
    |> Enum.map(fn
      {:eq, lines} -> {:same, lines}
      {:ins, lines} -> {:added, lines}
      {:del, lines} -> {:removed, lines}
    end)
  end

  @spec summary([change()]) :: %{added: non_neg_integer(), removed: non_neg_integer()}
  def summary(changes) do
    Enum.reduce(changes, %{added: 0, removed: 0}, fn
      {:added, lines}, totals -> %{totals | added: totals.added + length(lines)}
      {:removed, lines}, totals -> %{totals | removed: totals.removed + length(lines)}
      {:same, _lines}, totals -> totals
    end)
  end

  @spec digest(String.t()) :: String.t()
  def digest(text), do: :crypto.hash(:sha256, text) |> Base.encode16(case: :lower)
end
