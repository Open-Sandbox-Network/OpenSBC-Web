defmodule OpenSbc.Records.Application.DraftActions do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Domain.Listings.ListingAccess
  alias OpenSbc.Records.Application.{AppendEntry, SuggestionRepository}
  alias OpenSbc.Records.Domain.{Draft, Entry}

  @spec perform(Viewer.t(), Draft.t(), DateTime.t()) ::
          {:ok, {:entry, Entry.t()}} | {:error, :not_found | :forbidden}
  def perform(viewer, %Draft{action: :entry} = draft, now) do
    with {:ok, sandbox} <- FetchSandboxSummary.call(draft.sandbox_id, viewer),
         :ok <- ListingAccess.authorize_manage(sandbox),
         {:ok, entry} <- AppendEntry.call(sandbox.id, entry_content(draft.content, viewer), now) do
      {:ok, {:entry, entry}}
    end
  end

  def perform(viewer, %Draft{action: :suggestion} = draft, now) do
    repository = SuggestionRepository.impl()

    with true <- Viewer.staff?(viewer) || {:error, :forbidden},
         %{status: :pending} = suggestion <-
           repository.get(draft.content["suggestion_id"]) || {:error, :not_found},
         {:ok, entry} <-
           AppendEntry.call(
             suggestion.sandbox_id,
             %{
               kind: :event,
               title: suggestion.title,
               body: suggestion.body,
               occurred_on: suggestion.occurred_on,
               corrects_sequence: nil,
               signers: [signer(viewer)]
             },
             now
           ) do
      :ok = repository.resolve(suggestion.id, :approved, viewer.id, now)
      {:ok, {:entry, entry}}
    else
      %{status: _resolved} -> {:error, :not_found}
      error -> error
    end
  end

  defp entry_content(content, viewer) do
    %{
      kind: Entry.kind_from_param(content["kind"]),
      title: content["title"],
      body: content["body"],
      occurred_on: content["occurred_on"] && Date.from_iso8601!(content["occurred_on"]),
      corrects_sequence: content["corrects"],
      signers: [signer(viewer)]
    }
  end

  @spec signer(Viewer.t()) :: Entry.signer()
  def signer(%Viewer{id: id, username: username}), do: %{user_id: id, username: username}
end
