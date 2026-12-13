defmodule OpenSbc.Records.Application.ShowDraft do
  @moduledoc false

  alias OpenSbc.Accounts.Application.ShowConfirmationMethods
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Domain.Listings.ListingDeletion
  alias OpenSbc.Records.Application.{DraftRepository, SuggestionRepository, TransferRepository}
  alias OpenSbc.Records.Domain.{Draft, Entry, Transfer}

  @type preview :: %{
          kind: Entry.kind(),
          title: String.t(),
          body: String.t() | nil,
          occurred_on: Date.t() | nil,
          corrects: pos_integer() | nil,
          note: String.t() | nil
        }

  @type view :: %{
          token: String.t(),
          action: Draft.action(),
          preview: preview(),
          sandbox: %{name: String.t(), slug: String.t()},
          methods: ShowConfirmationMethods.methods()
        }

  @spec call(Viewer.t() | nil, String.t(), DateTime.t()) :: {:ok, view()} | {:error, :not_found}
  def call(%Viewer{} = viewer, token, %DateTime{} = now) when is_binary(token) do
    with {:ok, draft} <- fetch(viewer, token, now),
         {:ok, sandbox} <- FetchSandboxSummary.call(draft.sandbox_id, viewer),
         {:ok, preview} <- preview(draft) do
      {:ok,
       %{
         token: token,
         action: draft.action,
         preview: preview,
         sandbox: %{name: sandbox.name, slug: sandbox.slug},
         methods: ShowConfirmationMethods.call(viewer)
       }}
    end
  end

  def call(_viewer, _token, _now), do: {:error, :not_found}

  @spec fetch(Viewer.t(), String.t(), DateTime.t()) :: {:ok, Draft.t()} | {:error, :not_found}
  def fetch(%Viewer{id: user_id}, token, now) when is_binary(token) and byte_size(token) <= 64 do
    case DraftRepository.impl().fetch(Draft.digest(token)) do
      %Draft{} = draft ->
        if Draft.usable?(draft, user_id, now), do: {:ok, draft}, else: {:error, :not_found}

      nil ->
        {:error, :not_found}
    end
  end

  def fetch(_viewer, _token, _now), do: {:error, :not_found}

  defp preview(%Draft{action: :entry, content: content}) do
    {:ok,
     %{
       kind: Entry.kind_from_param(content["kind"]),
       title: content["title"],
       body: content["body"],
       occurred_on: content["occurred_on"] && Date.from_iso8601!(content["occurred_on"]),
       corrects: content["corrects"],
       note: nil
     }}
  end

  defp preview(%Draft{action: :transfer_start, content: content}) do
    {:ok,
     %{
       kind: :transfer,
       title: "Transfer ownership to @#{content["to_username"]}",
       body: content["message"],
       occurred_on: nil,
       corrects: nil,
       note:
         "@#{content["to_username"]} has 7 days to accept. Ownership moves only when they sign too."
     }}
  end

  defp preview(%Draft{action: :transfer_accept, content: content}) do
    case TransferRepository.impl().get(content["transfer_id"]) do
      %Transfer{status: :pending} = transfer ->
        {:ok,
         %{
           kind: :transfer,
           title: Transfer.entry_title(transfer),
           body: transfer.message,
           occurred_on: nil,
           corrects: nil,
           note: "Signing makes you the owner of #{transfer.sandbox_name}."
         }}

      _closed ->
        {:error, :not_found}
    end
  end

  defp preview(%Draft{action: :delete, content: content}) do
    {:ok,
     %{
       kind: :deleted,
       title: ListingDeletion.entry_title(),
       body: content["reason"],
       occurred_on: nil,
       corrects: nil,
       note:
         "Signing deletes this sandbox with its reviews, comments, updates, jobs, policy history and website checks. This cannot be undone. Its records stay public."
     }}
  end

  defp preview(%Draft{action: :suggestion, content: content}) do
    case SuggestionRepository.impl().get(content["suggestion_id"]) do
      %{status: :pending} = suggestion ->
        {:ok,
         %{
           kind: :event,
           title: suggestion.title,
           body: suggestion.body,
           occurred_on: suggestion.occurred_on,
           corrects: nil,
           note: "Suggested by @#{suggestion.username}."
         }}

      _resolved ->
        {:error, :not_found}
    end
  end
end
