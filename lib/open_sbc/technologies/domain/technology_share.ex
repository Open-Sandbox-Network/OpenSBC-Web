defmodule OpenSbc.Technologies.Domain.TechnologyShare do
  @moduledoc false

  alias OpenSbc.Technologies.Domain.UsageRow

  @type part :: %{
          slot: pos_integer() | nil,
          name: String.t(),
          slug: String.t() | nil,
          icon_file: String.t() | nil,
          platform_count: non_neg_integer(),
          share: float()
        }

  @type usage :: %{
          name: String.t(),
          slug: String.t(),
          icon_file: String.t() | nil,
          platform_count: non_neg_integer(),
          share: float()
        }

  @spec usage([UsageRow.t()], non_neg_integer()) :: [usage()]
  def usage(rows, covered_count) do
    rows
    |> Enum.uniq_by(&{&1.sandbox_id, &1.technology_id})
    |> Enum.group_by(& &1.technology_id)
    |> Enum.map(fn {_id, [first | _] = technology_rows} ->
      count = length(technology_rows)

      %{
        name: first.name,
        slug: first.slug,
        icon_file: first.icon_file,
        platform_count: count,
        share: if(covered_count > 0, do: count * 100 / covered_count, else: 0.0)
      }
    end)
    |> Enum.sort_by(&{-&1.platform_count, String.downcase(&1.name)})
  end

  @spec parts([usage()], pos_integer()) :: %{total: non_neg_integer(), parts: [part()]}
  def parts(usage, slots) do
    total = Enum.sum_by(usage, & &1.platform_count)
    {leading, rest} = Enum.split(usage, slots)

    named =
      leading
      |> Enum.with_index(1)
      |> Enum.map(fn {technology, slot} ->
        %{
          slot: slot,
          name: technology.name,
          slug: technology.slug,
          icon_file: technology.icon_file,
          platform_count: technology.platform_count,
          share: portion(technology.platform_count, total)
        }
      end)

    other_count = Enum.sum_by(rest, & &1.platform_count)

    other =
      if other_count > 0,
        do: [
          %{
            slot: nil,
            name: "Other",
            slug: nil,
            icon_file: nil,
            platform_count: other_count,
            share: portion(other_count, total)
          }
        ],
        else: []

    %{total: total, parts: named ++ other}
  end

  defp portion(_count, 0), do: 0.0
  defp portion(count, total), do: count * 100 / total
end
