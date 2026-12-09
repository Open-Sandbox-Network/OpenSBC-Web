defmodule OpenSbc.Technologies.Application.CatalogueLookup do
  @moduledoc false

  alias OpenSbc.Technologies.Application.TechnologyCatalogue
  alias OpenSbc.Technologies.Domain.{Category, FormInput, Technology}

  @spec technology(term()) :: {:ok, Technology.t()} | :none | :invalid
  def technology(value) do
    case FormInput.positive_integer(value) do
      {:ok, id} -> found(TechnologyCatalogue.impl().fetch_technology(id))
      :none -> :none
      :error -> :invalid
    end
  end

  @spec category(term()) :: {:ok, Category.t()} | :none | :invalid
  def category(value) do
    case FormInput.positive_integer(value) do
      {:ok, id} -> found(TechnologyCatalogue.impl().fetch_category(id))
      :none -> :none
      :error -> :invalid
    end
  end

  defp found({:ok, value}), do: {:ok, value}
  defp found({:error, :not_found}), do: :invalid
end
