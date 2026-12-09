defmodule OpenSbc.Technologies.Application.ShowTechnology do
  @moduledoc false

  alias OpenSbc.Technologies.Application.{TechnologyCatalogue, UsageReader}
  alias OpenSbc.Technologies.Domain.{Ranking, Technology, TechnologySlug, TechnologyUsage}

  @related_limit 10

  @type page :: %{
          technology: Technology.t(),
          covered_count: non_neg_integer(),
          platform_count: non_neg_integer(),
          uses: [TechnologyUsage.category_use()],
          default_categories: [String.t()],
          related: [Ranking.ranked_technology()]
        }

  @spec call(String.t()) :: {:ok, page()} | {:error, :not_found}
  def call(raw_slug) when is_binary(raw_slug) do
    with true <-
           (String.valid?(raw_slug) and byte_size(raw_slug) <= TechnologySlug.max_length()) ||
             {:error, :not_found},
         {:ok, technology} <-
           TechnologyCatalogue.impl().fetch_technology_by_slug(String.downcase(raw_slug)) do
      {:ok, page(technology)}
    end
  end

  defp page(%Technology{id: id} = technology) do
    rows = UsageReader.impl().usage_around(id)
    platform_count = TechnologyUsage.platform_count(rows, id)

    %{
      technology: technology,
      covered_count: UsageReader.impl().covered_sandbox_count(),
      platform_count: platform_count,
      uses: TechnologyUsage.uses_by_category(rows, id, UsageReader.impl().labels_around(id)),
      default_categories: default_categories(id, platform_count),
      related: TechnologyUsage.co_occurring(rows, id, @related_limit)
    }
  end

  defp default_categories(technology_id, 0),
    do: TechnologyCatalogue.impl().default_category_names(technology_id)

  defp default_categories(_technology_id, _platform_count), do: []
end
