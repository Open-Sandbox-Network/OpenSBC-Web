defmodule OpenSbc.Technologies.Application.ShowTechnologyStatistics do
  @moduledoc false

  alias OpenSbc.Technologies.Application.{TechnologyCatalogue, UsageReader}

  alias OpenSbc.Technologies.Domain.{
    EngineStatistics,
    FormInput,
    Ranking,
    Technology,
    TechnologyShare
  }

  @unused_match_limit 24
  @share_slots 7
  @most_used_limit 12

  @type statistics :: %{
          usage_share: %{total: non_neg_integer(), parts: [TechnologyShare.part()]},
          most_used: [TechnologyShare.usage()],
          top_technology: TechnologyShare.usage() | nil,
          covered_count: non_neg_integer(),
          listed_count: non_neg_integer(),
          technology_count: non_neg_integer(),
          known_engine_count: non_neg_integer(),
          top_engine: EngineStatistics.engine_part() | nil,
          median_stack_size: number(),
          engine_share: EngineStatistics.engine_share(),
          adoption: EngineStatistics.adoption(),
          category_groups: [Ranking.group_ranking()]
        }

  @type search :: %{
          match_count: non_neg_integer(),
          groups: [Ranking.group_ranking()],
          unused: [Technology.t()]
        }

  @type page :: %{
          search_text: String.t(),
          covered_count: non_neg_integer(),
          statistics: statistics() | nil,
          search: search() | nil
        }

  @spec call(term()) :: {:ok, page()}
  def call(raw_search) do
    search_text = search_text(raw_search)
    rows = UsageReader.impl().published_usage()
    ranking = Ranking.rank_categories(rows)
    covered_count = Ranking.covered_count(rows)
    page = %{search_text: search_text, covered_count: covered_count, statistics: nil, search: nil}

    if search_text == "",
      do: {:ok, %{page | statistics: statistics(rows, ranking, covered_count)}},
      else: {:ok, %{page | search: search(rows, ranking, search_text)}}
  end

  defp search_text(raw_search) do
    case FormInput.read_line(raw_search, Ranking.search_max_length()) do
      {:ok, text} -> text
      {:error, :too_long} -> ""
    end
  end

  defp statistics(rows, ranking, covered_count) do
    engines = EngineStatistics.engine_share(rows)
    engine_category = EngineStatistics.engine_category()
    usage = TechnologyShare.usage(rows, covered_count)

    %{
      usage_share: TechnologyShare.parts(usage, @share_slots),
      most_used: Enum.take(usage, @most_used_limit),
      top_technology: List.first(usage),
      covered_count: covered_count,
      listed_count: UsageReader.impl().published_sandbox_count(),
      technology_count: EngineStatistics.distinct_technology_count(rows),
      known_engine_count: engines.known_count,
      top_engine: Enum.find(engines.parts, &(&1.slug != nil)),
      median_stack_size: rows |> EngineStatistics.stack_sizes() |> EngineStatistics.median(),
      engine_share: engines,
      adoption:
        EngineStatistics.engine_adoption(
          rows,
          EngineStatistics.adoption_lines(engines),
          DateTime.utc_now()
        ),
      category_groups:
        ranking
        |> Enum.reject(&(&1.key == engine_category))
        |> Ranking.group_categories()
    }
  end

  defp search(rows, ranking, search_text) do
    categories = Ranking.filter_categories(ranking, search_text)
    used = MapSet.new(rows, & &1.technology_id)

    unused =
      TechnologyCatalogue.impl().list_technologies()
      |> Enum.reject(&MapSet.member?(used, &1.id))
      |> Enum.filter(&Ranking.matches_search?(&1, search_text))
      |> Enum.take(@unused_match_limit)

    %{
      match_count: Ranking.matched_technology_count(categories),
      groups: Ranking.group_categories(categories),
      unused: unused
    }
  end
end
