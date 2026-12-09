defmodule OpenSbc.Technologies.Domain.Admin.CategoryGroup do
  @moduledoc false

  @groups [{"website", "Website"}, {"game", "Game"}, {"infrastructure", "Infrastructure"}]

  @type category :: %{
          required(:id) => pos_integer(),
          required(:name) => String.t(),
          required(:group_name) => String.t(),
          required(:position) => integer(),
          optional(atom()) => term()
        }

  @spec label(String.t() | nil) :: String.t()
  def label(group) do
    case List.keyfind(@groups, group, 0) do
      {_group, label} -> label
      nil -> "Uncategorised"
    end
  end

  @spec grouped([category()]) :: [{String.t(), [category()]}]
  def grouped(categories) do
    categories
    |> Enum.group_by(& &1.group_name)
    |> Enum.sort_by(fn {group, _items} -> rank(group) end)
    |> Enum.map(fn {group, items} ->
      {label(group), Enum.sort_by(items, &{&1.position, &1.name})}
    end)
  end

  @spec select_options([category()]) :: [{String.t(), [{String.t(), pos_integer()}]}]
  def select_options(categories) do
    categories
    |> grouped()
    |> Enum.map(fn {label, items} -> {label, Enum.map(items, &{&1.name, &1.id})} end)
  end

  defp rank(group) do
    Enum.find_index(@groups, fn {name, _label} -> name == group end) || length(@groups)
  end
end
