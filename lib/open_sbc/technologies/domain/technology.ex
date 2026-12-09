defmodule OpenSbc.Technologies.Domain.Technology do
  @moduledoc false

  @enforce_keys [:id, :name, :slug]
  defstruct [:id, :name, :slug, :icon_file]

  @type t :: %__MODULE__{
          id: pos_integer(),
          name: String.t(),
          slug: String.t(),
          icon_file: String.t() | nil
        }
end
