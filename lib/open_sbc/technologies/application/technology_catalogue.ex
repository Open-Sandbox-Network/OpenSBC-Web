defmodule OpenSbc.Technologies.Application.TechnologyCatalogue do
  @moduledoc false

  alias OpenSbc.Technologies.Domain.{Category, Technology}

  @callback list_categories() :: [Category.t()]
  @callback fetch_category(id :: pos_integer()) :: {:ok, Category.t()} | {:error, :not_found}
  @callback fetch_category_by_slug(slug :: String.t()) ::
              {:ok, Category.t()} | {:error, :not_found}
  @callback list_technologies() :: [Technology.t()]
  @callback fetch_technology(id :: pos_integer()) :: {:ok, Technology.t()} | {:error, :not_found}
  @callback fetch_technology_by_slug(slug :: String.t()) ::
              {:ok, Technology.t()} | {:error, :not_found}
  @callback default_category_names(technology_id :: pos_integer()) :: [String.t()]

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
