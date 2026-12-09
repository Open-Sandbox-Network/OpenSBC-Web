defmodule OpenSbc.Technologies.Domain.Category do
  @moduledoc false

  @groups [{"website", "Website"}, {"game", "Game"}, {"infrastructure", "Infrastructure"}]
  @group_names Enum.map(@groups, &elem(&1, 0))
  @uncategorised_label "Uncategorised"

  @enforce_keys [:id, :name, :slug]
  defstruct [:id, :name, :slug, :group_name, position: 0]

  @type t :: %__MODULE__{
          id: pos_integer(),
          name: String.t(),
          slug: String.t(),
          group_name: String.t() | nil,
          position: integer()
        }

  @spec groups() :: [{String.t(), String.t()}]
  def groups, do: @groups

  @spec uncategorised_label() :: String.t()
  def uncategorised_label, do: @uncategorised_label

  @spec known_group?(String.t() | nil) :: boolean()
  def known_group?(group_name), do: group_name in @group_names

  @spec group_label(String.t() | nil) :: String.t()
  def group_label(group_name) do
    case List.keyfind(@groups, group_name, 0) do
      {_name, label} -> label
      nil -> @uncategorised_label
    end
  end

  @spec group_index(String.t() | nil) :: non_neg_integer()
  def group_index(group_name) do
    Enum.find_index(@group_names, &(&1 == group_name)) || length(@group_names)
  end

  @spec sort([t()]) :: [t()]
  def sort(categories), do: Enum.sort_by(categories, &sort_key/1)

  @spec sort_key(t()) :: {non_neg_integer(), integer(), String.t()}
  def sort_key(%__MODULE__{} = category) do
    {group_index(category.group_name), category.position, String.downcase(category.name)}
  end
end
