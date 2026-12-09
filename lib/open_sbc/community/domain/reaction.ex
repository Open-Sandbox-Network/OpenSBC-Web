defmodule OpenSbc.Community.Domain.Reaction do
  @moduledoc false

  @reactions [
    {"like", "Like"},
    {"celebrate", "Celebrate"},
    {"insightful", "Insightful"},
    {"support", "Support"}
  ]

  @type tally_row :: %{reaction: String.t(), count: non_neg_integer(), mine: boolean()}
  @type entry :: %{slug: String.t(), label: String.t(), count: non_neg_integer(), mine: boolean()}

  @spec valid?(term()) :: boolean()
  def valid?(slug) when is_binary(slug), do: List.keymember?(@reactions, slug, 0)
  def valid?(_slug), do: false

  @spec tally([tally_row()]) :: [entry()]
  def tally(rows) do
    by_reaction = Map.new(rows, &{&1.reaction, &1})

    for {slug, label} <- @reactions do
      row = Map.get(by_reaction, slug, %{count: 0, mine: false})
      %{slug: slug, label: label, count: row.count, mine: row.mine}
    end
  end
end
