defmodule OpenSbc.Technologies.Domain.Ranking do
  @moduledoc false

  alias OpenSbc.Search.Domain.Folding
  alias OpenSbc.Technologies.Domain.{Category, UsageRow}

  @uncategorised_key "uncategorised"
  @search_max_length 80

  @type ranked_technology :: %{
          id: pos_integer(),
          name: String.t(),
          slug: String.t(),
          icon_file: String.t() | nil,
          platform_count: non_neg_integer()
        }

  @type category_ranking :: %{
          key: String.t(),
          name: String.t(),
          group_name: String.t() | nil,
          position: integer(),
          technologies: [ranked_technology()]
        }

  @type group_ranking :: %{key: String.t(), label: String.t(), categories: [category_ranking()]}

  @spec uncategorised_key() :: String.t()
  def uncategorised_key, do: @uncategorised_key

  @spec search_max_length() :: pos_integer()
  def search_max_length, do: @search_max_length

  @spec covered_count([UsageRow.t()]) :: non_neg_integer()
  def covered_count(rows), do: rows |> Enum.uniq_by(& &1.sandbox_id) |> length()

  @spec rank_categories([UsageRow.t()]) :: [category_ranking()]
  def rank_categories(rows) do
    rows
    |> Enum.group_by(&category_key/1)
    |> Enum.map(fn {key, [first | _] = members} ->
      %{
        key: key,
        name: first.category_name || Category.uncategorised_label(),
        group_name: if(first.category_slug, do: first.group_name),
        position: first.category_position || 0,
        technologies: rank_technologies(members)
      }
    end)
    |> Enum.sort_by(&category_sort_key/1)
  end

  @spec rank_technologies([UsageRow.t()]) :: [ranked_technology()]
  def rank_technologies(rows) do
    rows
    |> Enum.group_by(& &1.technology_id)
    |> Enum.map(fn {_technology_id, [first | _] = members} ->
      %{
        id: first.technology_id,
        name: first.name,
        slug: first.slug,
        icon_file: first.icon_file,
        platform_count: members |> Enum.uniq_by(& &1.sandbox_id) |> length()
      }
    end)
    |> Enum.sort_by(&{-&1.platform_count, String.downcase(&1.name), &1.id})
  end

  @spec group_categories([category_ranking()]) :: [group_ranking()]
  def group_categories(categories) do
    categories
    |> Enum.chunk_by(&group_key/1)
    |> Enum.map(fn [first | _] = members ->
      key = group_key(first)
      %{key: key, label: Category.group_label(key), categories: members}
    end)
  end

  @spec filter_categories([category_ranking()], String.t()) :: [category_ranking()]
  def filter_categories(categories, ""), do: categories

  def filter_categories(categories, search) do
    categories
    |> Enum.map(fn category ->
      if category_matches?(category, search) do
        category
      else
        %{
          category
          | technologies: Enum.filter(category.technologies, &matches_search?(&1, search))
        }
      end
    end)
    |> Enum.reject(&(&1.technologies == []))
  end

  @spec matches_search?(%{name: String.t(), slug: String.t()}, String.t()) :: boolean()
  def matches_search?(_technology, ""), do: true

  def matches_search?(%{name: name, slug: slug}, search) do
    Folding.contains?(name, search) or
      String.contains?(slug, String.replace(Folding.fold(search), ~r/\s+/u, "-"))
  end

  @spec matched_technology_count([category_ranking()]) :: non_neg_integer()
  def matched_technology_count(categories) do
    categories |> Enum.flat_map(& &1.technologies) |> Enum.uniq_by(& &1.id) |> length()
  end

  @spec share_percent(number(), number()) :: float()
  def share_percent(part, whole) when whole > 0 and part > 0,
    do: min(100.0, round(part / whole * 1000) / 10)

  def share_percent(_part, _whole), do: 0.0

  defp category_key(%UsageRow{category_slug: nil}), do: @uncategorised_key
  defp category_key(%UsageRow{category_slug: slug}), do: slug

  defp category_matches?(%{key: @uncategorised_key}, _search), do: false

  defp category_matches?(category, search),
    do: matches_search?(%{name: category.name, slug: category.key}, search)

  defp category_sort_key(category) do
    {if(category.key == @uncategorised_key, do: 1, else: 0),
     Category.group_index(category.group_name), category.position, String.downcase(category.name)}
  end

  defp group_key(%{key: @uncategorised_key}), do: @uncategorised_key
  defp group_key(%{group_name: nil}), do: "other"
  defp group_key(%{group_name: group_name}), do: group_name
end
