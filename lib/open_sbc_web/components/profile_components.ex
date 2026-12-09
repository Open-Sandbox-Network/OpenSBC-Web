defmodule OpenSbcWeb.ProfileComponents do
  @moduledoc false

  use OpenSbcWeb, :html

  alias OpenSbc.Profiles.Domain.{Profile, SourceLink, SourceLinkEntry}
  alias OpenSbcWeb.MediaUrls

  attr :links, :list, required: true
  attr :removable, :boolean, default: false

  def source_link_list(assigns) do
    ~H"""
    <ul class="profiles-source-links">
      <li :for={link <- @links} class="profiles-source-link">
        <.icon name="code" class="icon--small" />
        <div class="profiles-source-link__text">
          <a href={link.url} rel="nofollow noopener ugc">{link.label || SourceLinkEntry.path(link)}</a>
          <span class="subtle">
            {SourceLink.forge_label(link.forge)}<span :if={link.label}> · {SourceLinkEntry.path(link)}</span>
          </span>
        </div>
        <.action_button
          :if={@removable}
          action={~p"/settings/source-links/#{link.id}"}
          method="delete"
          variant="quiet"
          size="small"
        >
          <.icon name="trash" class="icon--small" /> Remove
          <span class="visually-hidden">{SourceLinkEntry.path(link)}</span>
        </.action_button>
      </li>
    </ul>
    """
  end

  attr :username, :string, required: true
  attr :vouched, :boolean, required: true

  def vouch_button(assigns) do
    ~H"""
    <.action_button
      :if={@vouched}
      action={~p"/users/#{@username}/vouch"}
      method="delete"
      variant="quiet"
    >
      <.icon name="check" class="icon--small" /> Withdraw vouch
    </.action_button>
    <.action_button :if={!@vouched} action={~p"/users/#{@username}/vouch"} variant="primary">
      <.icon name="thumbs-up" class="icon--small" /> Vouch
    </.action_button>
    """
  end

  attr :person, OpenSbc.Profiles.Domain.Person, required: true

  def person_card(assigns) do
    ~H"""
    <li class="card card--interactive profiles-person">
      <div class="profiles-person__heading">
        <.avatar
          name={Profile.name(@person)}
          src={MediaUrls.url(@person.avatar_file)}
          size="large"
        />
        <div class="profiles-person__names">
          <a href={~p"/users/#{@person.username}"} class="card__link profiles-person__name">
            {Profile.name(@person)}
          </a>
          <span class="card__meta">@{@person.username}</span>
        </div>
      </div>
      <p :if={@person.bio_excerpt != ""} class="muted line-clamp">{@person.bio_excerpt}</p>
      <div
        :if={@person.initiative_member or @person.vouch_count > 0}
        class="cluster cluster--tight profiles-person__facts"
      >
        <.badge :if={@person.initiative_member} tone="accent">OpenSBC Initiative</.badge>
        <span :if={@person.vouch_count > 0} class="card__meta profiles-person__vouches">
          <.icon name="thumbs-up" class="icon--small" /> {vouch_count_label(@person.vouch_count)}
        </span>
      </div>
    </li>
    """
  end

  attr :page, :integer, required: true
  attr :has_next, :boolean, required: true
  attr :path, :string, required: true
  attr :params, :map, default: %{}

  def page_links(assigns) do
    ~H"""
    <nav :if={@page > 1 or @has_next} class="pagination" aria-label="Pages">
      <.link_button
        :if={@page > 1}
        href={page_href(@path, @params, @page - 1)}
        variant="quiet"
        rel="prev"
      >
        <.icon name="arrow-left" /> Previous
      </.link_button>
      <span class="muted">Page {@page}</span>
      <.link_button :if={@has_next} href={page_href(@path, @params, @page + 1)} rel="next">
        Next <.icon name="arrow-right" />
      </.link_button>
    </nav>
    """
  end

  @spec vouch_count_label(non_neg_integer()) :: String.t()
  def vouch_count_label(1), do: "1 vouch"
  def vouch_count_label(count), do: "#{count} vouches"

  defp page_href(path, params, page) do
    query =
      params
      |> Map.reject(fn {_key, value} -> value in [nil, ""] end)
      |> then(fn query -> if page == 1, do: query, else: Map.put(query, "page", page) end)

    if map_size(query) == 0, do: path, else: path <> "?" <> URI.encode_query(query)
  end
end
