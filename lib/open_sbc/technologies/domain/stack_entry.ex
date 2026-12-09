defmodule OpenSbc.Technologies.Domain.StackEntry do
  @moduledoc false

  alias OpenSbc.Technologies.Domain.{Category, Technology}

  @enforce_keys [:id, :technology]
  defstruct [:id, :technology, :category, :assigned_at]

  @type t :: %__MODULE__{
          id: pos_integer(),
          technology: Technology.t(),
          category: Category.t() | nil,
          assigned_at: DateTime.t() | nil
        }

  @spec sort_key(t()) :: tuple()
  def sort_key(%__MODULE__{category: nil, technology: technology}),
    do: {1, 0, 0, String.downcase(technology.name)}

  def sort_key(%__MODULE__{category: %Category{} = category, technology: technology}) do
    {0, Category.group_index(category.group_name), category.position,
     String.downcase(technology.name)}
  end

  @spec category_name(t()) :: String.t()
  def category_name(%__MODULE__{category: nil}), do: Category.uncategorised_label()
  def category_name(%__MODULE__{category: %Category{name: name}}), do: name
end
