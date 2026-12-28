defmodule OpenSbcWeb.DirectoryComponents do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.MonitoringComponents, only: [site_state_marker: 1]

  alias OpenSbc.Directory.Domain.{DirectoryEntry, DirectoryQuery}
  alias OpenSbcWeb.MediaUrls

  @spec index_path(DirectoryQuery.t()) :: String.t()
  def index_path(%DirectoryQuery{} = query) do
    case DirectoryQuery.to_params(query) do
      [] -> ~p"/index"
      params -> ~p"/index" <> "?" <> URI.encode_query(params)
    end
  end

  @spec count_label(non_neg_integer(), String.t(), String.t()) :: String.t()
  def count_label(1, singular, _plural), do: "1 " <> singular
  def count_label(count, _singular, plural), do: format_count(count) <> " " <> plural

  @spec format_count(integer()) :: String.t()
  def format_count(count) when is_integer(count) and count < 0, do: "-" <> format_count(-count)

  def format_count(count) when is_integer(count), do: OpenSbc.Input.Domain.Text.grouped(count)

  @spec member_name(%{username: String.t(), display_name: String.t() | nil}) :: String.t()
  def member_name(%{display_name: name}) when is_binary(name) and name != "", do: name
  def member_name(%{username: username}), do: username

  attr :entry, DirectoryEntry, required: true
  attr :sponsored, :boolean, default: false
  attr :campaign_id, :integer, default: nil
  attr :tracking_visitor, :string, required: true

  def sandbox_row(assigns) do
    ~H"""
    <li class="directory-row">
      <.platform_icon name={@entry.name} src={MediaUrls.url(@entry.icon_file)} />
      <div class="directory-row__body">
        <div class="cluster cluster--tight">
          <a
            class="directory-row__name card__link"
            href={sandbox_row_path(@entry.slug, @campaign_id, @tracking_visitor)}
          >
            {@entry.name}
          </a>
          <.site_state_marker state={@entry.site_state} />
          <.domain_verified_badge :if={@entry.verified} />
          <.badge :if={@entry.featured} tone="positive">Featured</.badge>
          <.badge :if={@sponsored} tone="accent">Sponsored</.badge>
          <details :if={@sponsored} class="directory-row__sponsor-info">
            <summary>Why this ad?</summary>
            <p>
              This listing is sponsored because its owner has an active promotion. Promotion
              affects visibility, not ratings or review counts.
            </p>
          </details>
        </div>
        <p :if={@entry.description} class="directory-row__description line-clamp muted">
          {@entry.description}
        </p>
      </div>
      <img
        :if={@campaign_id}
        class="ad-view-pixel"
        src={
          ~p"/advertising/#{@campaign_id}/view?token=#{OpenSbcWeb.PromotionTracking.token(
            @campaign_id,
            "view",
            @tracking_visitor
          )}"
        }
        alt=""
        width="1"
        height="1"
      />
      <div class="directory-row__meta">
        <.stars :if={@entry.rating_count > 0} value={@entry.average_rating} />
        <span :if={@entry.rating_count == 0} class="subtle">No ratings yet</span>
        <span class="subtle">{count_label(@entry.review_count, "review", "reviews")}</span>
        <.access_stage stage={@entry.access_stage} />
      </div>
    </li>
    """
  end

  def sandbox_row_path(slug, nil, _visitor), do: ~p"/sandboxes/#{slug}"
  def sandbox_row_path(_slug, campaign_id, visitor) do
    token = OpenSbcWeb.PromotionTracking.token(campaign_id, "click", visitor)
    ~p"/advertising/#{campaign_id}/click?token=#{token}"
  end

  attr :entry, DirectoryEntry, required: true

  def sandbox_card(assigns) do
    ~H"""
    <article class="card card--interactive directory-card">
      <div class="directory-card__head">
        <.platform_icon name={@entry.name} src={MediaUrls.url(@entry.icon_file)} />
        <div class="stack stack--tight">
          <h3 class="card__title">
            <a class="card__link" href={~p"/sandboxes/#{@entry.slug}"}>{@entry.name}</a>
          </h3>
          <.stars
            :if={@entry.rating_count > 0}
            value={@entry.average_rating}
            count={@entry.rating_count}
          />
          <span :if={@entry.rating_count == 0} class="subtle">No ratings yet</span>
        </div>
      </div>
      <p :if={@entry.description} class="directory-card__description line-clamp muted">
        {@entry.description}
      </p>
      <div class="cluster cluster--tight card__meta">
        <.domain_verified_badge :if={@entry.verified} />
        <span>{count_label(@entry.review_count, "written review", "written reviews")}</span>
      </div>
    </article>
    """
  end

  attr :entries, :list, required: true

  def icon_mosaic(assigns) do
    ~H"""
    <ul class="home-mosaic" aria-label="Sandboxes on the Index">
      <li :for={entry <- @entries}>
        <a href={~p"/sandboxes/#{entry.slug}"} class="home-mosaic__tile" title={entry.name}>
          <img
            src={MediaUrls.url(entry.icon_file)}
            alt={entry.name}
            width="72"
            height="72"
            decoding="async"
          />
        </a>
      </li>
    </ul>
    """
  end

  attr :links, :list, required: true
  attr :slug, :string, required: true
  attr :can_manage, :boolean, default: false

  def source_links(assigns) do
    ~H"""
    <ul :if={@links != []} class="directory-sources">
      <li :for={link <- @links}>
        <a href={link.url} rel="noopener nofollow ugc" class="directory-sources__link">
          <.icon name="code" class="icon--small" />
          <span>{link.label || source_name(link)}</span>
        </a>
        <.action_button
          :if={@can_manage}
          action={~p"/sandboxes/#{@slug}/source-links/#{link.id}"}
          method="delete"
          variant="quiet"
          size="small"
          aria-label={"Remove " <> (link.label || source_name(link))}
          title="Remove link"
        >
          <.icon name="trash" class="icon--small" />
        </.action_button>
      </li>
    </ul>
    """
  end

  attr :comment, :map, required: true
  attr :slug, :string, required: true
  attr :page, :integer, required: true

  def wall_comment(assigns) do
    ~H"""
    <li class="directory-comment" id={"comment-#{@comment.id}"}>
      <.avatar
        name={member_name(@comment)}
        src={MediaUrls.url(@comment.avatar_file)}
        size="small"
      />
      <div class="stack stack--tight directory-comment__main">
        <div class="byline">
          <a href={~p"/users/#{@comment.username}"}>{member_name(@comment)}</a>
          <.badge :if={@comment.by_owner} tone="accent">Runs this sandbox</.badge>
          <.date at={@comment.at} />
        </div>
        <p class="directory-comment__body">{@comment.body}</p>
      </div>
      <.action_button
        :if={@comment.can_remove}
        action={~p"/sandboxes/#{@slug}/comments/#{@comment.id}"}
        method="delete"
        variant="quiet"
        size="small"
        params={if @page > 1, do: %{"page" => @page}, else: %{}}
      >
        Remove
      </.action_button>
    </li>
    """
  end

  attr :slug, :string, required: true
  attr :page, :integer, required: true
  attr :has_next, :boolean, required: true

  def comment_pager(assigns) do
    ~H"""
    <nav :if={@page > 1 or @has_next} class="pagination" aria-label="Comment pages">
      <.link_button
        :if={@page > 1}
        href={comment_page_path(@slug, @page - 1)}
        variant="quiet"
        rel="prev"
      >
        <.icon name="arrow-left" /> Newer
      </.link_button>
      <span class="muted">Page {@page}</span>
      <.link_button :if={@has_next} href={comment_page_path(@slug, @page + 1)} rel="next">
        Older <.icon name="arrow-right" />
      </.link_button>
    </nav>
    """
  end

  @spec comment_page_path(String.t(), pos_integer()) :: String.t()
  def comment_page_path(slug, 1), do: ~p"/sandboxes/#{slug}" <> "#comments"
  def comment_page_path(slug, page), do: ~p"/sandboxes/#{slug}?#{[page: page]}" <> "#comments"

  defp source_name(%{handle: handle, repo: nil, host: host}), do: host <> "/" <> handle

  defp source_name(%{handle: handle, repo: repo, host: host}),
    do: host <> "/" <> handle <> "/" <> repo
end
