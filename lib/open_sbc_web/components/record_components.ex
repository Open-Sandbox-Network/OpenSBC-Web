defmodule OpenSbcWeb.RecordComponents do
  @moduledoc false

  use OpenSbcWeb, :html

  alias OpenSbc.Records.Domain.Entry

  @spec kind_path(String.t(), Entry.kind() | nil) :: String.t()
  def kind_path(base, nil), do: base

  def kind_path(base, kind),
    do: base <> "?" <> URI.encode_query(%{"type" => Atom.to_string(kind)})

  @spec kind_params(Entry.kind() | nil) :: map()
  def kind_params(nil), do: %{}
  def kind_params(kind), do: %{"type" => Atom.to_string(kind)}

  attr :base, :string, required: true
  attr :current, :atom, default: nil

  def kind_filter(assigns) do
    ~H"""
    <nav class="segmented" aria-label="Record type">
      <a href={@base} aria-current={is_nil(@current) && "true"}>All</a>
      <a
        :for={kind <- Entry.kinds()}
        href={kind_path(@base, kind)}
        aria-current={@current == kind && "true"}
      >
        {Entry.label(kind)}
      </a>
    </nav>
    """
  end

  attr :entry, Entry, required: true
  attr :show_sandbox, :boolean, default: true

  def record_card(assigns) do
    ~H"""
    <li class="record">
      <div class="record__meta">
        <span class={["record__kind", "record__kind--#{@entry.kind}"]}>{Entry.label(@entry.kind)}</span>
        <a
          :if={@show_sandbox}
          href={~p"/sandboxes/#{@entry.sandbox_slug}/records"}
          class="record__sandbox"
        >
          {@entry.sandbox_name}
        </a>
        <span class="subtle">
          <.date at={@entry.occurred_on || @entry.recorded_at} />
        </span>
      </div>
      <h2 class="record__title">
        <a class="card__link" href={~p"/records/#{@entry.id}"}>{@entry.title}</a>
      </h2>
      <p class="subtle">
        Signed by {signer_names(@entry)} · #{@entry.sequence} · <code>{short_hash(@entry.hash)}</code>
      </p>
    </li>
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

  @spec signer_names(Entry.t()) :: String.t()
  def signer_names(%Entry{signers: []}), do: "OpenSBC"

  def signer_names(%Entry{signers: signers}),
    do: Enum.map_join(signers, " and ", &("@" <> &1.username))

  @spec short_hash(String.t()) :: String.t()
  def short_hash(hash), do: binary_part(hash, 0, 12)
end
