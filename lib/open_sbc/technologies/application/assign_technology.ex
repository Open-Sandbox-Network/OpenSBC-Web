defmodule OpenSbc.Technologies.Application.AssignTechnology do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer

  alias OpenSbc.Technologies.Application.{
    CatalogueLookup,
    StackManagement,
    StackRepository,
    TechnologyCatalogue
  }

  alias OpenSbc.Technologies.Domain.{Category, Technology}

  @client_category "client"
  @studio_category "studio"

  @type result :: %{
          technology: Technology.t(),
          categories: [Category.t()],
          outcome: :attached | :already_listed
        }

  @spec call(Viewer.t() | nil, String.t(), map()) ::
          {:ok, result()}
          | {:error, :not_found | :forbidden | {:invalid, [{atom(), String.t()}]}}
  def call(viewer, sandbox_slug, params) when is_map(params) do
    with {:ok, sandbox} <- StackManagement.open(sandbox_slug, viewer),
         {:ok, technology, category} <- read(params) do
      targets = targets(category, params["with_studio"] == "true")

      outcomes =
        Enum.map(targets, fn target ->
          StackRepository.impl().attach(sandbox.id, technology.id, category_id(target), viewer.id)
        end)

      outcome = if :attached in outcomes, do: :attached, else: :already_listed

      if outcome == :attached do
        StackManagement.record(
          viewer,
          sandbox,
          "assign_technology",
          technology.id,
          details(technology, targets)
        )
      end

      {:ok,
       %{technology: technology, categories: Enum.reject(targets, &is_nil/1), outcome: outcome}}
    end
  end

  defp read(params) do
    technology = CatalogueLookup.technology(params["technology_id"])
    category = CatalogueLookup.category(params["category_id"])

    case {technology, category} do
      {{:ok, technology}, {:ok, category}} -> {:ok, technology, category}
      {{:ok, technology}, :none} -> {:ok, technology, nil}
      _invalid -> {:error, {:invalid, errors(technology, category)}}
    end
  end

  defp errors(technology, category) do
    technology_errors =
      if match?({:ok, _technology}, technology),
        do: [],
        else: [technology_id: "Choose a technology from the list."]

    category_errors =
      if category == :invalid, do: [category_id: "Choose a category from the list."], else: []

    technology_errors ++ category_errors
  end

  defp targets(nil, _with_studio), do: [nil]

  defp targets(%Category{slug: @client_category} = category, true) do
    case TechnologyCatalogue.impl().fetch_category_by_slug(@studio_category) do
      {:ok, studio} -> [category, studio]
      {:error, :not_found} -> [category]
    end
  end

  defp targets(%Category{} = category, _with_studio), do: [category]

  defp category_id(nil), do: nil
  defp category_id(%Category{id: id}), do: id

  defp details(technology, targets) do
    case Enum.reject(targets, &is_nil/1) do
      [] -> technology.name
      categories -> "#{technology.name} as #{Enum.map_join(categories, ", ", & &1.name)}"
    end
  end
end
