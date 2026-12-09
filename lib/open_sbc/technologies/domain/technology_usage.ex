defmodule OpenSbc.Technologies.Domain.TechnologyUsage do
  @moduledoc false

  alias OpenSbc.Technologies.Domain.{Category, Ranking, UsageRow}

  @type sandbox_use :: %{
          id: pos_integer(),
          name: String.t(),
          slug: String.t(),
          icon_file: String.t() | nil,
          label: String.t() | nil
        }

  @type category_use :: %{
          key: String.t(),
          name: String.t(),
          platform_count: non_neg_integer(),
          sandboxes: [sandbox_use()]
        }

  @type category_label :: %{
          sandbox_id: pos_integer(),
          category_id: pos_integer(),
          label: String.t()
        }

  @spec platform_count([UsageRow.t()], pos_integer()) :: non_neg_integer()
  def platform_count(rows, technology_id) do
    rows
    |> Enum.filter(&(&1.technology_id == technology_id))
    |> Enum.uniq_by(& &1.sandbox_id)
    |> length()
  end

  @spec uses_by_category([UsageRow.t()], pos_integer(), [category_label()]) :: [category_use()]
  def uses_by_category(rows, technology_id, labels) do
    label_for = Map.new(labels, &{{&1.sandbox_id, &1.category_id}, &1.label})

    rows
    |> Enum.filter(&(&1.technology_id == technology_id))
    |> Enum.group_by(&(&1.category_slug || Ranking.uncategorised_key()))
    |> Enum.map(fn {key, [first | _] = members} ->
      sandboxes =
        members
        |> Enum.uniq_by(& &1.sandbox_id)
        |> Enum.map(&sandbox_use(&1, label_for))
        |> Enum.sort_by(&{String.downcase(&1.name), &1.id})

      %{
        key: key,
        name: first.category_name || Category.uncategorised_label(),
        platform_count: length(sandboxes),
        sandboxes: sandboxes
      }
    end)
    |> Enum.sort_by(&use_sort_key/1)
  end

  @spec co_occurring([UsageRow.t()], pos_integer(), non_neg_integer()) :: [
          Ranking.ranked_technology()
        ]
  def co_occurring(rows, technology_id, limit) do
    users =
      rows
      |> Enum.filter(&(&1.technology_id == technology_id))
      |> MapSet.new(& &1.sandbox_id)

    rows
    |> Enum.filter(&(&1.technology_id != technology_id and MapSet.member?(users, &1.sandbox_id)))
    |> Ranking.rank_technologies()
    |> Enum.take(limit)
  end

  defp sandbox_use(row, label_for) do
    %{
      id: row.sandbox_id,
      name: row.sandbox_name,
      slug: row.sandbox_slug,
      icon_file: row.sandbox_icon_file,
      label: if(row.category_id, do: Map.get(label_for, {row.sandbox_id, row.category_id}))
    }
  end

  defp use_sort_key(use) do
    {if(use.key == Ranking.uncategorised_key(), do: 1, else: 0), -use.platform_count,
     String.downcase(use.name)}
  end
end
