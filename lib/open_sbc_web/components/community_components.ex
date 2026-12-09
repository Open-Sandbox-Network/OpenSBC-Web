defmodule OpenSbcWeb.CommunityComponents do
  @moduledoc false

  use OpenSbcWeb, :html

  alias OpenSbc.Community.Domain.{Job, WebAddress}
  alias OpenSbcWeb.MediaUrls

  attr :update, :map, required: true
  attr :sandbox_slug, :string, required: true
  attr :viewer, :any, default: nil
  attr :return_to, :string, required: true

  def update_card(assigns) do
    assigns =
      assign(assigns, :href, ~p"/sandboxes/#{assigns.sandbox_slug}/updates/#{assigns.update.id}")

    ~H"""
    <article id={"update-#{@update.id}"} class="card community-update">
      <a
        :if={@update.cover_file}
        href={@href}
        class="community-update__cover"
        tabindex="-1"
        aria-hidden="true"
      >
        <img src={MediaUrls.url(@update.cover_file)} alt="" loading="lazy" decoding="async" />
      </a>
      <div class="stack stack--tight">
        <div :if={@update.status == "draft"} class="cluster cluster--tight">
          <.badge tone="warning">Draft</.badge>
        </div>
        <h3 class="card__title community-update__title"><a href={@href}>{@update.title}</a></h3>
        <p class="byline">
          <a href={~p"/users/#{@update.author_username}"}>{@update.author_name}</a>
          <.date at={@update.shown_at} />
        </p>
      </div>
      <p :if={@update.preview != ""} class="muted">{@update.preview}</p>
      <div class="cluster cluster--spread">
        <.reaction_bar
          update_id={@update.id}
          reactions={@update.reactions}
          viewer={@viewer}
          return_to={@return_to <> "#update-#{@update.id}"}
          enabled={@update.status == "published"}
        />
        <a :if={@update.status == "published"} href={@href <> "#comments"} class="subtle">
          {comment_count_label(@update.comment_count)}
        </a>
      </div>
    </article>
    """
  end

  attr :update_id, :integer, required: true
  attr :reactions, :list, required: true
  attr :viewer, :any, default: nil
  attr :return_to, :string, required: true
  attr :enabled, :boolean, default: true

  def reaction_bar(assigns) do
    assigns = assign(assigns, :interactive, assigns.viewer != nil and assigns.enabled)

    ~H"""
    <form
      :if={@interactive}
      action={~p"/updates/#{@update_id}/reactions"}
      method="post"
      class="community-reactions"
      aria-label="React to this update"
    >
      <input type="hidden" name="_csrf_token" value={get_csrf_token()} />
      <input type="hidden" name="return_to" value={@return_to} />
      <button
        :for={reaction <- @reactions}
        type="submit"
        name="reaction"
        value={reaction.slug}
        class="community-reactions__button"
        aria-pressed={to_string(reaction.mine)}
      >
        {reaction.label} <span class="numeric">{reaction.count}</span>
      </button>
    </form>
    <p :if={!@interactive and Enum.any?(@reactions, &(&1.count > 0))} class="community-reactions">
      <span
        :for={reaction <- @reactions}
        :if={reaction.count > 0}
        class="community-reactions__count"
      >
        {reaction.label} <span class="numeric">{reaction.count}</span>
      </span>
    </p>
    """
  end

  attr :job, :map, required: true
  attr :show_sandbox, :boolean, default: true

  def job_card(assigns) do
    ~H"""
    <article class="card card--interactive community-job">
      <div class="cluster cluster--tight">
        <.badge tone="accent">{Job.position_label(@job)}</.badge>
        <.badge :if={@job.status != "open"} tone="warning">{Job.status_label(@job.status)}</.badge>
        <span class="subtle">{Job.compensation_label(@job.compensation_type)}</span>
      </div>
      <h3 class="card__title">
        <a href={~p"/jobs/#{@job.id}"} class="card__link">{@job.title}</a>
      </h3>
      <p :if={@show_sandbox} class="byline">
        <.platform_icon
          name={@job.sandbox_name}
          src={MediaUrls.url(@job.sandbox_icon_file)}
          size="small"
        />
        <span>{@job.sandbox_name}</span>
      </p>
      <p :if={@job.preview != ""} class="muted">{@job.preview}</p>
      <p class="subtle">
        Posted <.date at={@job.inserted_at} />
        <span :if={@job.deadline}>· Apply by <.date at={@job.deadline} /></span>
      </p>
    </article>
    """
  end

  attr :suggestion, :map, required: true
  attr :viewer, :any, default: nil
  attr :return_to, :string, required: true

  def suggestion_item(assigns) do
    assigns =
      assign(assigns, :can_vote, assigns.viewer != nil and assigns.suggestion.status == "pending")

    ~H"""
    <li class="card community-suggestion">
      <div class="community-suggestion__votes">
        <.action_button
          :if={@can_vote}
          action={~p"/suggestions/#{@suggestion.id}/vote"}
          method={if @suggestion.voted, do: "delete", else: "post"}
          params={%{"return_to" => @return_to}}
          size="small"
          variant={if @suggestion.voted, do: "primary", else: nil}
          aria-pressed={to_string(@suggestion.voted)}
          aria-label={vote_label(@suggestion)}
        >
          <.icon name="thumbs-up" class="icon--small" />
          <span class="numeric">{@suggestion.votes}</span>
        </.action_button>
        <span :if={!@can_vote} class="community-suggestion__count">
          <.icon name="thumbs-up" class="icon--small" />
          <span class="numeric">{@suggestion.votes}</span>
          <span class="visually-hidden">{if @suggestion.votes == 1, do: "vote", else: "votes"}</span>
        </span>
      </div>
      <div class="stack stack--tight community-suggestion__body">
        <div class="cluster cluster--tight">
          <h3 class="card__title">{@suggestion.title}</h3>
          <.badge :if={@suggestion.status == "approved"} tone="positive">Approved</.badge>
          <.badge :if={@suggestion.status == "declined"}>Declined</.badge>
        </div>
        <p class="community-suggestion__details">{@suggestion.details}</p>
        <p :if={WebAddress.safe?(@suggestion.source_url)}>
          <a href={@suggestion.source_url} rel="nofollow noopener ugc">
            Source <.icon name="external" class="icon--small" />
          </a>
        </p>
        <p class="byline">
          <a href={~p"/users/#{@suggestion.author_username}"}>{@suggestion.author_name}</a>
          <.date at={@suggestion.inserted_at} />
        </p>
      </div>
    </li>
    """
  end

  attr :action, :string, required: true
  attr :label, :string, default: "Delete"
  attr :question, :string, required: true
  attr :confirm, :string, default: "Delete"

  def confirm_delete(assigns) do
    ~H"""
    <details class="community-confirm">
      <summary class="button button--danger button--small">
        <.icon name="trash" class="icon--small" /> {@label}
      </summary>
      <div class="community-confirm__panel">
        <p>{@question}</p>
        <.action_button action={@action} method="delete" variant="danger" size="small">
          {@confirm}
        </.action_button>
      </div>
    </details>
    """
  end

  def without_blank_values(map) when is_map(map),
    do: Map.reject(map, fn {_key, value} -> value in [nil, ""] end)

  def comment_count_label(0), do: "No comments"
  def comment_count_label(1), do: "1 comment"
  def comment_count_label(count), do: "#{count} comments"

  defp vote_label(%{voted: true, votes: votes}), do: "Remove your vote (#{votes} in total)"
  defp vote_label(%{votes: votes}), do: "Vote for this suggestion (#{votes} in total)"
end
