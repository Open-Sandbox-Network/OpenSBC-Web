defmodule OpenSbcWeb.SandboxTechnologyHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.TechnologyComponents

  alias OpenSbc.Technologies.Domain.{Category, StackEntry, Suggestion}

  embed_templates "sandbox_technology_html/*"

  attr :groups, :list, required: true

  def stack_groups(assigns) do
    ~H"""
    <div class="technologies-stack">
      <section
        :for={group <- @groups}
        class="technologies-stack__group"
        aria-labelledby={"stack-group-" <> group.key}
      >
        <h3 id={"stack-group-" <> group.key} class="technologies-stack__group-title">
          {group.label}
        </h3>
        <div :for={section <- group.categories} class="technologies-stack__category">
          <p class="technologies-stack__name">
            <span>{section.name}</span>
            <.badge :if={section.label} tone="accent">{section.label}</.badge>
          </p>
          <ul :if={section.entries != []} class="tag-list">
            <li :for={entry <- section.entries}>
              <.technology_chip technology={entry.technology} />
            </li>
          </ul>
        </div>
      </section>
    </div>
    """
  end

  attr :suggestion, Suggestion, required: true
  attr :can_vote, :boolean, required: true
  attr :return_to, :string, required: true

  def suggestion_card(assigns) do
    ~H"""
    <li id={"suggestion-#{@suggestion.id}"} class="card technologies-suggestion">
      <div class="cluster cluster--spread">
        <div class="stack stack--tight">
          <h3 class="technologies-suggestion__name">
            <a :if={@suggestion.technology_slug} href={technology_path(@suggestion.technology_slug)}>
              {@suggestion.technology_name}
            </a>
            <span :if={!@suggestion.technology_slug}>{@suggestion.proposed_name}</span>
            <span :if={@suggestion.category_name} class="subtle">{@suggestion.category_name}</span>
          </h3>
          <p class="byline">
            <span>
              Suggested by <a href={~p"/users/#{@suggestion.username}"}>@{@suggestion.username}</a>
            </span>
            <.date :if={@suggestion.suggested_at} at={@suggestion.suggested_at} />
          </p>
        </div>
        <.badge tone={status_tone(@suggestion.status)}>{status_label(@suggestion.status)}</.badge>
      </div>
      <p :if={@suggestion.note} class="technologies-suggestion__note">{@suggestion.note}</p>
      <div class="cluster">
        <.action_button
          :if={@can_vote and Suggestion.pending?(@suggestion) and !@suggestion.viewer_voted}
          action={~p"/technology-suggestions/#{@suggestion.id}/vote"}
          params={%{"return_to" => @return_to}}
          size="small"
        >
          <.icon name="thumbs-up" class="icon--small" /> Upvote
        </.action_button>
        <.action_button
          :if={@can_vote and Suggestion.pending?(@suggestion) and @suggestion.viewer_voted}
          action={~p"/technology-suggestions/#{@suggestion.id}/vote"}
          method="delete"
          params={%{"return_to" => @return_to}}
          size="small"
          variant="quiet"
        >
          Remove vote
        </.action_button>
        <span class="muted numeric">{vote_count_text(@suggestion.vote_count)}</span>
      </div>
    </li>
    """
  end

  def technology_options(vocabulary), do: Enum.map(vocabulary, &{&1.name, &1.id})

  def category_options(categories) do
    Category.groups()
    |> Enum.map(fn {group_name, group_label} ->
      {group_label,
       for(
         category <- categories,
         category.group_name == group_name,
         do: {category.name, category.id}
       )}
    end)
    |> Enum.reject(fn {_group_label, options} -> options == [] end)
  end

  def stack_summary(page) do
    "#{technology_count_text(page.technology_count)} in #{category_count_text(page.category_count)}"
  end

  def category_count_text(1), do: "1 category"
  def category_count_text(count), do: "#{count} categories"

  def suggestion_count_text(count), do: "#{count} shown"

  def vote_count_text(1), do: "1 upvote"
  def vote_count_text(count), do: "#{count} upvotes"

  def entry_category(%StackEntry{} = entry), do: StackEntry.category_name(entry)

  def import_hint(true) do
    "A CSV export from the Wappalyzer browser extension. Technologies missing from the catalogue are added to it."
  end

  def import_hint(false) do
    "A CSV export from the Wappalyzer browser extension. Names that are not in the catalogue are listed back so you can suggest them."
  end

  defp status_tone("approved"), do: "positive"
  defp status_tone(_status), do: nil

  defp status_label("approved"), do: "Approved"
  defp status_label(_status), do: "Waiting for review"
end
