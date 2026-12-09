defmodule OpenSbc.Technologies.Domain.UsageRow do
  @moduledoc false

  @enforce_keys [:sandbox_id, :technology_id, :name, :slug]
  defstruct [
    :sandbox_id,
    :technology_id,
    :name,
    :slug,
    :icon_file,
    :category_id,
    :category_name,
    :category_slug,
    :group_name,
    :category_position,
    :assigned_at,
    :sandbox_name,
    :sandbox_slug,
    :sandbox_icon_file
  ]

  @type t :: %__MODULE__{
          sandbox_id: pos_integer(),
          technology_id: pos_integer(),
          name: String.t(),
          slug: String.t(),
          icon_file: String.t() | nil,
          category_id: pos_integer() | nil,
          category_name: String.t() | nil,
          category_slug: String.t() | nil,
          group_name: String.t() | nil,
          category_position: integer() | nil,
          assigned_at: DateTime.t() | nil,
          sandbox_name: String.t() | nil,
          sandbox_slug: String.t() | nil,
          sandbox_icon_file: String.t() | nil
        }
end
