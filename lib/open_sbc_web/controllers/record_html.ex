defmodule OpenSbcWeb.RecordHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  alias OpenSbc.Records.Domain.Entry

  embed_templates "record_html/*"

  @spec records_path(Entry.kind() | nil, map() | nil) :: String.t()
  def records_path(kind, sandbox) do
    params =
      []
      |> then(&if(sandbox, do: [{"sandbox", sandbox.slug} | &1], else: &1))
      |> then(&if(kind, do: [{"type", Atom.to_string(kind)} | &1], else: &1))

    if params == [], do: ~p"/records", else: ~p"/records" <> "?" <> URI.encode_query(params)
  end

  @spec page_params(map()) :: map()
  def page_params(page) do
    %{}
    |> then(&if(page.kind, do: Map.put(&1, "type", Atom.to_string(page.kind)), else: &1))
    |> then(&if(page.sandbox, do: Map.put(&1, "sandbox", page.sandbox.slug), else: &1))
  end

  attr :entry, Entry, required: true

  def record_card(assigns) do
    ~H"""
    <li class="record">
      <div class="record__meta">
        <span class={["record__kind", "record__kind--#{@entry.kind}"]}>{Entry.label(@entry.kind)}</span>
        <a href={~p"/records?#{[sandbox: @entry.sandbox_slug]}"} class="record__sandbox">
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

  @spec signer_names(Entry.t()) :: String.t()
  def signer_names(%Entry{signers: []}), do: "OpenSBC"

  def signer_names(%Entry{signers: signers}),
    do: Enum.map_join(signers, " and ", &("@" <> &1.username))

  @spec short_hash(String.t()) :: String.t()
  def short_hash(hash), do: binary_part(hash, 0, 12)
end
