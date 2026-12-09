defmodule OpenSbc.Technologies.Domain.EngineStatistics do
  @moduledoc false

  alias OpenSbc.Technologies.Domain.{Ranking, UsageRow}

  @engine_category "engine"
  @top_engine_parts 4
  @adoption_lines 3

  @type engine_part :: %{
          key: String.t(),
          label: String.t(),
          technology_id: pos_integer() | nil,
          slug: String.t() | nil,
          platform_count: pos_integer(),
          share: float(),
          slot: pos_integer() | nil,
          members: [String.t()]
        }

  @type engine_share :: %{known_count: non_neg_integer(), parts: [engine_part()]}

  @type adoption_line :: %{
          technology_id: pos_integer(),
          label: String.t(),
          slug: String.t(),
          slot: pos_integer() | nil
        }

  @type adoption :: %{
          quarters: [String.t()],
          series: [
            %{
              technology_id: pos_integer(),
              label: String.t(),
              slug: String.t(),
              slot: pos_integer() | nil,
              values: [non_neg_integer()]
            }
          ]
        }

  @spec engine_category() :: String.t()
  def engine_category, do: @engine_category

  @spec median([number()]) :: number()
  def median([]), do: 0

  def median(values) do
    sorted = Enum.sort(values)
    count = length(sorted)
    middle = div(count, 2)

    if rem(count, 2) == 1,
      do: Enum.at(sorted, middle),
      else: (Enum.at(sorted, middle - 1) + Enum.at(sorted, middle)) / 2
  end

  @spec stack_sizes([UsageRow.t()]) :: [pos_integer()]
  def stack_sizes(rows) do
    rows
    |> Enum.group_by(& &1.sandbox_id, & &1.technology_id)
    |> Enum.map(fn {_sandbox_id, technology_ids} -> technology_ids |> Enum.uniq() |> length() end)
  end

  @spec distinct_technology_count([UsageRow.t()]) :: non_neg_integer()
  def distinct_technology_count(rows), do: rows |> Enum.uniq_by(& &1.technology_id) |> length()

  @spec engine_share([UsageRow.t()], non_neg_integer()) :: engine_share()
  def engine_share(rows, limit \\ @top_engine_parts) do
    engines_by_sandbox =
      rows
      |> Enum.filter(&(&1.category_slug == @engine_category))
      |> Enum.group_by(& &1.sandbox_id)
      |> Enum.map(fn {_sandbox_id, engine_rows} ->
        Enum.uniq_by(engine_rows, & &1.technology_id)
      end)

    {single, several} = Enum.split_with(engines_by_sandbox, &match?([_engine], &1))
    known_count = length(engines_by_sandbox)

    ranked =
      single
      |> Enum.map(fn [row] -> row end)
      |> Enum.group_by(& &1.technology_id)
      |> Enum.map(fn {_technology_id, [row | _] = members} -> {row, length(members)} end)
      |> Enum.sort_by(fn {row, count} ->
        {-count, String.downcase(row.name), row.technology_id}
      end)

    {top, rest} = Enum.split(ranked, limit)

    %{
      known_count: known_count,
      parts:
        top_parts(top, known_count) ++
          several_part(length(several), known_count, limit) ++ other_part(rest, known_count)
    }
  end

  @spec adoption_lines(engine_share()) :: [adoption_line()]
  def adoption_lines(%{parts: parts}) do
    parts
    |> Enum.filter(&(&1.technology_id != nil))
    |> Enum.take(@adoption_lines)
    |> Enum.map(&Map.take(&1, [:technology_id, :label, :slug, :slot]))
  end

  @spec engine_adoption([UsageRow.t()], [adoption_line()], DateTime.t()) :: adoption()
  def engine_adoption(rows, lines, until) do
    wanted = MapSet.new(lines, & &1.technology_id)

    first_quarters =
      rows
      |> Enum.filter(&adoption_row?(&1, wanted))
      |> Enum.reduce(%{}, fn row, quarters_by_technology ->
        quarter = quarter_index(row.assigned_at)

        Map.update(quarters_by_technology, row.technology_id, %{row.sandbox_id => quarter}, fn
          sandboxes -> Map.update(sandboxes, row.sandbox_id, quarter, &min(&1, quarter))
        end)
      end)

    case first_quarters |> Map.values() |> Enum.flat_map(&Map.values/1) do
      [] ->
        %{quarters: [], series: []}

      seen ->
        adoption_series(
          lines,
          first_quarters,
          Enum.min(seen),
          max(Enum.max(seen), quarter_index(until))
        )
    end
  end

  @spec axis_ticks(number(), pos_integer()) :: [non_neg_integer()]
  def axis_ticks(max_value, intervals \\ 4)
  def axis_ticks(max_value, _intervals) when max_value <= 0, do: [0, 1]

  def axis_ticks(max_value, intervals) do
    rough = max_value / intervals
    magnitude = :math.pow(10, floor(:math.log10(rough)))
    factor = Enum.find([1, 2, 5, 10], 10, &(&1 * magnitude >= rough))
    step = max(1, round(factor * magnitude))
    top = ceil(max_value / step) * step

    Enum.map(0..div(top, step), &(&1 * step))
  end

  @spec quarter_index(%{year: integer(), month: pos_integer()}) :: integer()
  def quarter_index(%{year: year, month: month}), do: year * 4 + div(month - 1, 3)

  @spec quarter_label(integer()) :: String.t()
  def quarter_label(index), do: "Q#{rem(index, 4) + 1} #{div(index, 4)}"

  defp adoption_row?(row, wanted) do
    row.category_slug == @engine_category and row.assigned_at != nil and
      MapSet.member?(wanted, row.technology_id)
  end

  defp adoption_series(lines, first_quarters, start, finish) do
    span = Range.new(start, finish, 1)

    series =
      Enum.map(lines, fn line ->
        added =
          first_quarters |> Map.get(line.technology_id, %{}) |> Map.values() |> Enum.frequencies()

        values = span |> Enum.map(&Map.get(added, &1, 0)) |> Enum.scan(&(&1 + &2))
        Map.put(line, :values, values)
      end)

    %{quarters: Enum.map(span, &quarter_label/1), series: series}
  end

  defp top_parts(top, known_count) do
    top
    |> Enum.with_index(1)
    |> Enum.map(fn {{row, count}, slot} ->
      %{
        key: row.slug,
        label: row.name,
        technology_id: row.technology_id,
        slug: row.slug,
        platform_count: count,
        share: Ranking.share_percent(count, known_count),
        slot: slot,
        members: [row.name]
      }
    end)
  end

  defp several_part(0, _known_count, _limit), do: []

  defp several_part(count, known_count, limit) do
    [
      %{
        key: "several",
        label: "Several engines",
        technology_id: nil,
        slug: nil,
        platform_count: count,
        share: Ranking.share_percent(count, known_count),
        slot: limit + 1,
        members: []
      }
    ]
  end

  defp other_part([], _known_count), do: []

  defp other_part(rest, known_count) do
    count = rest |> Enum.map(fn {_row, count} -> count end) |> Enum.sum()

    [
      %{
        key: "other",
        label: "Other",
        technology_id: nil,
        slug: nil,
        platform_count: count,
        share: Ranking.share_percent(count, known_count),
        slot: nil,
        members: Enum.map(rest, fn {row, _count} -> row.name end)
      }
    ]
  end
end
