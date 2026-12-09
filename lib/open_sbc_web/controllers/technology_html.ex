defmodule OpenSbcWeb.TechnologyHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.TechnologyComponents

  alias OpenSbcWeb.MediaUrls

  embed_templates "technology_html/*"

  attr :statistics, :map, required: true

  def statistics_view(assigns) do
    ~H"""
    <section class="card technologies-hero" aria-labelledby="usage-share-title">
      <header class="stack stack--tight">
        <h2 id="usage-share-title" class="technologies-chart-title">Share of technologies</h2>
        <p class="muted">
          How often each technology appears across the {sandbox_count_text(@statistics.covered_count)} with a recorded stack.
        </p>
      </header>
      <.usage_donut share={@statistics.usage_share} sandboxes={@statistics.covered_count} />
    </section>

    <ul class="stat-row technologies-kpis" aria-label="Headline numbers">
      <li class="stat">
        <span class="stat__value">{@statistics.covered_count}</span>
        <span class="stat__label">Sandboxes with a recorded stack</span>
        <span class="subtle">of {sandbox_count_text(@statistics.listed_count)} in the Index</span>
      </li>
      <li class="stat">
        <span class="stat__value">{@statistics.technology_count}</span>
        <span class="stat__label">Technologies in use</span>
        <span class="subtle">on at least one sandbox</span>
      </li>
      <li :if={@statistics.top_technology} class="stat">
        <span class="stat__value">
          <a href={technology_path(@statistics.top_technology.slug)}>
            {@statistics.top_technology.name}
          </a>
        </span>
        <span class="stat__label">Most used</span>
        <span class="subtle">
          on {@statistics.top_technology.platform_count} of {sandbox_count_text(
            @statistics.covered_count
          )}
        </span>
      </li>
      <li class="stat">
        <span class="stat__value">{number_text(@statistics.median_stack_size)}</span>
        <span class="stat__label">Median stack size</span>
        <span class="subtle">technologies per sandbox</span>
      </li>
    </ul>

    <div class="technologies-charts">
      <section class="card stack" aria-labelledby="most-used-title">
        <header class="stack stack--tight">
          <h2 id="most-used-title" class="technologies-chart-title">Most used</h2>
          <p class="muted">Share of sandboxes with a recorded stack that use each one.</p>
        </header>
        <.ranking_list
          technologies={@statistics.most_used}
          total={@statistics.covered_count}
          describe={:share}
        />
      </section>

      <section
        :if={@statistics.known_engine_count > 0}
        class="card stack"
        aria-labelledby="engine-share-title"
      >
        <header class="stack stack--tight">
          <h2 id="engine-share-title" class="technologies-chart-title">Engine market share</h2>
          <p class="muted">
            Of {sandbox_count_text(@statistics.known_engine_count)} with a known engine. Sandboxes that list more than one engine form their own part.
          </p>
        </header>
        <.engine_share share={@statistics.engine_share} />
      </section>

      <section
        :if={@statistics.adoption.quarters != []}
        class="card stack"
        aria-labelledby="adoption-title"
      >
        <header class="stack stack--tight">
          <h2 id="adoption-title" class="technologies-chart-title">Engine adoption over time</h2>
          <p class="muted">{adoption_caption(length(@statistics.adoption.series))}</p>
        </header>
        <.adoption_chart chart={@statistics.adoption} />
      </section>
    </div>

    <section class="stack stack--loose" aria-labelledby="category-shares-title">
      <header class="stack stack--tight">
        <h2 id="category-shares-title">Share of sandboxes by category</h2>
        <p class="muted">
          Share of the {sandbox_count_text(@statistics.covered_count)} with a recorded stack. Shares do not add up to 100% because a sandbox can use several technologies.
        </p>
      </header>
      <.category_groups
        :if={@statistics.category_groups != []}
        groups={@statistics.category_groups}
        total={@statistics.covered_count}
        mode={:share}
      />
      <p :if={@statistics.category_groups == []} class="muted">
        Only engines are recorded so far.
      </p>
    </section>
    """
  end

  attr :search, :map, required: true
  attr :search_text, :string, required: true
  attr :covered_count, :integer, required: true

  def search_results(assigns) do
    ~H"""
    <.empty_state
      :if={@search.groups == [] and @search.unused == []}
      title={"No technology matches “#{@search_text}”"}
    >
      <p>Check the spelling, or <a href={~p"/technologies"}>go back to the statistics</a>.</p>
    </.empty_state>

    <section
      :if={@search.groups != [] or @search.unused != []}
      class="stack stack--loose"
      aria-labelledby="results-title"
    >
      <header class="stack stack--tight">
        <h2 id="results-title">Results for “{@search_text}”</h2>
        <p class="muted" role="status">{results_summary(@search)}</p>
      </header>
      <.category_groups groups={@search.groups} total={@covered_count} mode={:count} show_all />
      <section :if={@search.unused != []} class="card stack" aria-labelledby="unused-title">
        <h3 id="unused-title">Not used by any listed sandbox yet</h3>
        <ul class="tag-list">
          <li :for={technology <- @search.unused}>
            <.technology_chip technology={technology} />
          </li>
        </ul>
      </section>
    </section>
    """
  end

  def adoption_caption(0),
    do:
      "Sandboxes that list each top engine, counted from the quarter the Index first recorded it."

  def adoption_caption(1),
    do:
      "Sandboxes that list the top engine, counted from the quarter the Index first recorded it."

  def adoption_caption(lines) do
    "Sandboxes that list each of the top #{lines} engines, counted from the quarter the Index first recorded it."
  end

  def results_summary(%{match_count: matches, unused: []}), do: "#{in_use_text(matches)}."

  def results_summary(%{match_count: matches, unused: unused}),
    do: "#{in_use_text(matches)}, #{length(unused)} not used yet."

  def usage_lede(%{platform_count: 0}), do: "No listed sandbox uses this technology yet."

  def usage_lede(%{platform_count: count, covered_count: covered}),
    do: "Used by #{count} of the #{sandbox_count_text(covered)} with a recorded stack."

  defp in_use_text(count), do: "#{technology_count_text(count)} in use"
end
