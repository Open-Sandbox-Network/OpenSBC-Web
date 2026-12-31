defmodule OpenSbcWeb.RecordComponents do
  @moduledoc false

  use OpenSbcWeb, :html

  alias OpenSbc.Input.Domain.Excerpt
  alias OpenSbc.Records.Domain.{Entry, RecordQuery}
  alias OpenSbcWeb.MediaUrls

  @excerpt_length 220

  attr :entry, Entry, required: true
  attr :show_sandbox, :boolean, default: true

  def record_card(assigns) do
    assigns = assign(assigns, :excerpt, Excerpt.from_markdown(assigns.entry.body, @excerpt_length))

    ~H"""
    <li class={["record", "record--#{@entry.kind}"]}>
      <div class="record__top">
        <span
          class={["record__kind", "record__kind--#{@entry.kind}"]}
          title={Entry.description(@entry.kind)}
        >
          <.icon name={Entry.icon(@entry.kind)} class="icon--small" />
          {Entry.label(@entry.kind)}
        </span>
        <span class="record__date subtle">
          <.date at={@entry.occurred_on || @entry.recorded_at} />
        </span>
      </div>
      <h2 class="record__title">
        <a class="card__link" href={~p"/records/#{@entry.id}"}>{@entry.title}</a>
      </h2>
      <p :if={@excerpt != ""} class="record__excerpt line-clamp muted">{@excerpt}</p>
      <div class="record__footer">
        <a
          :if={@show_sandbox}
          href={~p"/sandboxes/#{@entry.sandbox_slug}/records"}
          class="record__sandbox"
        >
          <.platform_icon
            name={@entry.sandbox_name}
            src={MediaUrls.url(@entry.sandbox_icon)}
            size="small"
          />
          <span class="record__sandbox-name">{@entry.sandbox_name}</span>
        </a>
        <span class="record__signature subtle">
          Signed by {signer_names(@entry)} · #{@entry.sequence} · <code>{short_hash(@entry.hash)}</code>
        </span>
      </div>
    </li>
    """
  end

  attr :base, :string, required: true
  attr :query, RecordQuery, required: true

  def record_filters(assigns) do
    ~H"""
    <form class="record-filters" action={@base} method="get" role="search">
      <div class="record-filters__search search">
        <.icon name="search" />
        <label for="record-search" class="visually-hidden">Search records</label>
        <input
          id="record-search"
          class="input"
          type="search"
          name="q"
          value={@query.text}
          placeholder="Search title, details or sandbox…"
          maxlength="100"
          autocomplete="off"
        />
      </div>
      <label for="record-type" class="visually-hidden">Record type</label>
      <select id="record-type" class="select record-filters__select" name="type">
        <option value="">All types</option>
        {Phoenix.HTML.Form.options_for_select(
          RecordQuery.kind_options(),
          @query.kind && Atom.to_string(@query.kind)
        )}
      </select>
      <label for="record-sort" class="visually-hidden">Sort by</label>
      <select id="record-sort" class="select record-filters__select" name="sort">
        {Phoenix.HTML.Form.options_for_select(RecordQuery.sort_options(), @query.sort)}
      </select>
      <.button type="submit" variant="primary" class="record-filters__submit">Search</.button>
    </form>
    """
  end

  attr :base, :string, required: true
  attr :query, RecordQuery, required: true

  def active_filters(assigns) do
    ~H"""
    <div :if={RecordQuery.filtered?(@query)} class="record-active cluster cluster--tight">
      <span class="record-active__label subtle">Active filters</span>
      <a :if={@query.text != ""} class="tag" href={filter_path(@base, @query, "q")}>
        <span class="truncate">{@query.text}</span>
        <.icon name="close" class="icon--small" />
        <span class="visually-hidden">Remove search filter</span>
      </a>
      <a :if={@query.kind} class="tag" href={filter_path(@base, @query, "type")}>
        {Entry.label(@query.kind)}
        <.icon name="close" class="icon--small" />
        <span class="visually-hidden">Remove type filter</span>
      </a>
      <a class="record-active__clear" href={@base}>Clear all</a>
    </div>
    """
  end

  def kind_legend(assigns) do
    ~H"""
    <details class="record-legend">
      <summary class="record-legend__summary">
        <.icon name="info" class="icon--small" />
        <span>What do the record types mean?</span>
        <.icon name="chevron-down" class="icon--small record-legend__chevron" />
      </summary>
      <ul class="record-legend__list">
        <li :for={kind <- Entry.kinds()} class="record-legend__item">
          <span class={["record__kind", "record__kind--#{kind}"]}>
            <.icon name={Entry.icon(kind)} class="icon--small" />
            {Entry.label(kind)}
          </span>
          <p class="record-legend__description muted">{Entry.description(kind)}</p>
        </li>
      </ul>
    </details>
    """
  end

  attr :slug, :string, required: true

  def suggest_event_form(assigns) do
    ~H"""
    <details class="panel record-suggest">
      <summary>Suggest an event</summary>
      <.form
        for={%{}}
        as={:suggestion}
        action={~p"/sandboxes/#{@slug}/record-suggestions"}
        class="form"
      >
        <.input
          id="suggestion-title"
          name="suggestion[title]"
          value=""
          label="What happened"
          maxlength="120"
          required
        />
        <.input
          id="suggestion-occurred-on"
          name="suggestion[occurred_on]"
          value=""
          type="date"
          label="When"
          optional
        />
        <.input
          id="suggestion-body"
          name="suggestion[body]"
          value=""
          type="textarea"
          label="Details and sources"
          rows="4"
          maxlength="10000"
          optional
        />
        <div class="form__actions">
          <.button type="submit">Send for review</.button>
        </div>
      </.form>
    </details>
    """
  end

  @spec query_path(String.t(), map()) :: String.t()
  def query_path(base, params) when map_size(params) == 0, do: base
  def query_path(base, params), do: base <> "?" <> URI.encode_query(params)

  @spec results_heading(RecordQuery.t()) :: String.t()
  def results_heading(%RecordQuery{text: text}) when text != "", do: "Search results"

  def results_heading(%RecordQuery{kind: kind}) when not is_nil(kind),
    do: Entry.label(kind) <> " records"

  def results_heading(%RecordQuery{}), do: "Latest records"

  defp filter_path(base, query, drop_key) do
    params =
      query
      |> RecordQuery.to_params()
      |> Map.drop([drop_key, "page"])

    query_path(base, params)
  end

  @spec signer_names(Entry.t()) :: String.t()
  def signer_names(%Entry{signers: []}), do: "OpenSBC"

  def signer_names(%Entry{signers: signers}),
    do: Enum.map_join(signers, " and ", &("@" <> &1.username))

  @spec short_hash(String.t()) :: String.t()
  def short_hash(hash), do: binary_part(hash, 0, 12)
end
