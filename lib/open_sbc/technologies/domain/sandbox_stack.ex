defmodule OpenSbc.Technologies.Domain.SandboxStack do
  @moduledoc false

  alias OpenSbc.Technologies.Domain.{Category, StackEntry}

  @uncategorised "uncategorised"

  @type category_section :: %{
          key: String.t(),
          group_key: String.t(),
          category: Category.t() | nil,
          name: String.t(),
          label: String.t() | nil,
          entries: [StackEntry.t()]
        }

  @type group_section :: %{key: String.t(), label: String.t(), categories: [category_section()]}

  @spec group([StackEntry.t()], [{Category.t(), String.t()}]) :: [group_section()]
  def group(entries, labelled_categories) do
    labels = Map.new(labelled_categories, fn {category, label} -> {category.id, label} end)

    listed =
      entries
      |> Enum.group_by(&section_key/1)
      |> Enum.map(fn {_key, [first | _] = members} ->
        section(first.category, labels, sort_by_name(members))
      end)

    present = MapSet.new(entries, &section_key/1)

    labelled_only =
      for {category, _label} <- labelled_categories,
          not MapSet.member?(present, category.id),
          do: section(category, labels, [])

    (listed ++ labelled_only)
    |> Enum.sort_by(&section_sort_key/1)
    |> Enum.chunk_by(& &1.group_key)
    |> Enum.map(fn [first | _] = sections ->
      %{key: first.group_key, label: group_label(first.group_key), categories: sections}
    end)
  end

  @spec technology_count([StackEntry.t()]) :: non_neg_integer()
  def technology_count(entries), do: entries |> Enum.uniq_by(& &1.technology.id) |> length()

  @spec category_count([StackEntry.t()]) :: non_neg_integer()
  def category_count(entries), do: entries |> Enum.uniq_by(&section_key/1) |> length()

  defp sort_by_name(entries), do: Enum.sort_by(entries, &String.downcase(&1.technology.name))

  defp section_key(%StackEntry{category: nil}), do: :uncategorised
  defp section_key(%StackEntry{category: %Category{id: id}}), do: id

  defp section(nil, _labels, entries) do
    %{
      key: @uncategorised,
      group_key: @uncategorised,
      category: nil,
      name: Category.uncategorised_label(),
      label: nil,
      entries: entries
    }
  end

  defp section(%Category{} = category, labels, entries) do
    %{
      key: category.slug,
      group_key: group_key(category),
      category: category,
      name: category.name,
      label: Map.get(labels, category.id),
      entries: entries
    }
  end

  defp group_key(%Category{group_name: group_name}) do
    if Category.known_group?(group_name), do: group_name, else: @uncategorised
  end

  defp group_label(@uncategorised), do: Category.uncategorised_label()
  defp group_label(group_key), do: Category.group_label(group_key)

  defp section_sort_key(%{category: nil}), do: {Category.group_index(nil), 1, 0, ""}

  defp section_sort_key(%{category: %Category{} = category, group_key: group_key}) do
    {Category.group_index(group_key), 0, category.position, String.downcase(category.name)}
  end
end
