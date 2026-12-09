defmodule OpenSbc.Technologies.Application.Admin.AdminTechnologyRepository do
  @moduledoc false

  alias OpenSbc.Technologies.Domain.Admin.CategoryGroup

  @type list_row :: %{
          id: pos_integer(),
          name: String.t(),
          slug: String.t(),
          icon_file: String.t() | nil,
          usage: non_neg_integer(),
          categories: [String.t()]
        }

  @type editor :: %{
          id: pos_integer(),
          name: String.t(),
          slug: String.t(),
          icon_file: String.t() | nil,
          category_ids: [pos_integer()],
          assignments: non_neg_integer()
        }

  @type attrs :: %{
          required(:name) => String.t(),
          required(:slug) => String.t(),
          required(:category_ids) => [pos_integer()],
          optional(:icon_media_id) => String.t()
        }

  @callback categories() :: [CategoryGroup.category()]
  @callback list(query :: String.t()) :: [list_row()]
  @callback fetch(id :: pos_integer()) :: {:ok, editor()} | {:error, :not_found}
  @callback slug_owner(slug :: String.t()) :: pos_integer() | nil
  @callback create(attrs(), actor_id :: pos_integer()) :: {:ok, pos_integer()}
  @callback update(id :: pos_integer(), attrs()) :: :ok | {:error, :not_found}
  @callback delete(id :: pos_integer()) :: {:ok, String.t()} | {:error, :not_found}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
