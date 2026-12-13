defmodule OpenSbc.Records.Application.DraftActions do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.FetchSandboxSummary

  alias OpenSbc.Directory.Application.Listings.{
    CaptureListingSnapshot,
    MarkReopened,
    MarkShutDown,
    TransferOwnership
  }

  alias OpenSbc.Directory.Domain.Listings.{ListingAccess, ListingDeletion}
  alias OpenSbc.Directory.Domain.SandboxSummary

  alias OpenSbc.Records.Application.{
    AppendEntry,
    DeleteListing,
    SnapshotRepository,
    SuggestionRepository,
    TransferRepository
  }

  alias OpenSbc.Records.Domain.{Draft, Entry, EntryRules, Transfer}

  @spec perform(Viewer.t(), Draft.t(), DateTime.t()) ::
          {:ok, {:entry, Entry.t()} | {:transfer_started, Transfer.t()} | {:deleted, Entry.t()}}
          | {:error,
             :not_found
             | :forbidden
             | :owner_changed
             | :already_pending
             | {:invalid, [{atom(), String.t()}]}}
  def perform(viewer, %Draft{action: :entry} = draft, now) do
    content = entry_content(draft.content, viewer)

    with {:ok, sandbox} <- FetchSandboxSummary.call(draft.sandbox_id, viewer),
         :ok <- ListingAccess.authorize_manage(sandbox),
         nil <- EntryRules.state_error(content.kind, sandbox.shut_down_on != nil),
         {:ok, snapshot} <- snapshot(content.kind, sandbox.id),
         {:ok, entry} <- AppendEntry.call(sandbox.id, content, now) do
      :ok = apply_effect(entry, snapshot, now)
      {:ok, {:entry, entry}}
    else
      message when is_binary(message) -> {:error, {:invalid, [kind: message]}}
      error -> error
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

  def perform(viewer, %Draft{action: :transfer_start} = draft, now) do
    repository = TransferRepository.impl()

    with {:ok, sandbox} <- FetchSandboxSummary.call(draft.sandbox_id, viewer),
         true <- SandboxSummary.active_owner_id(sandbox) == viewer.id || {:error, :forbidden},
         {:ok, transfer} <-
           repository.create(
             %Transfer{
               sandbox_id: sandbox.id,
               from_user_id: viewer.id,
               to_user_id: draft.content["to_user_id"],
               message: draft.content["message"],
               expires_at: Transfer.expires_at(now)
             },
             now
           ) do
      {:ok,
       {:transfer_started,
        %{transfer | sandbox_slug: sandbox.slug, to_username: draft.content["to_username"]}}}
    end
  end

  def perform(%Viewer{id: user_id} = viewer, %Draft{action: :transfer_accept} = draft, now) do
    repository = TransferRepository.impl()

    with %Transfer{to_user_id: ^user_id} = transfer <-
           repository.get(draft.content["transfer_id"]) || {:error, :not_found},
         true <- Transfer.open?(transfer, now) || {:error, :not_found},
         :ok <- move_ownership(repository, transfer, now),
         :ok <- repository.resolve(transfer.id, :accepted, now),
         {:ok, entry} <-
           AppendEntry.call(
             transfer.sandbox_id,
             %{
               kind: :transfer,
               title: Transfer.entry_title(transfer),
               body: transfer.message,
               occurred_on: nil,
               corrects_sequence: nil,
               signers: [
                 %{user_id: transfer.from_user_id, username: transfer.from_username},
                 signer(viewer)
               ]
             },
             now
           ) do
      {:ok, {:entry, entry}}
    else
      %Transfer{} -> {:error, :not_found}
      error -> error
    end
  end

  def perform(viewer, %Draft{action: :delete} = draft, now) do
    content = %{
      kind: :deleted,
      title: ListingDeletion.entry_title(),
      body: draft.content["reason"],
      occurred_on: nil,
      corrects_sequence: nil,
      signers: [signer(viewer)]
    }

    with {:ok, entry} <- DeleteListing.call(viewer, draft.sandbox_id, content, now) do
      {:ok, {:deleted, entry}}
    end
  end

  defp snapshot(:shutdown, sandbox_id), do: CaptureListingSnapshot.call(sandbox_id)
  defp snapshot(_kind, _sandbox_id), do: {:ok, nil}

  defp apply_effect(%Entry{kind: :shutdown} = entry, snapshot, now) do
    :ok = SnapshotRepository.impl().save(entry.id, snapshot)
    MarkShutDown.call(entry.sandbox_id, entry.occurred_on || DateTime.to_date(now), entry.id)
  end

  defp apply_effect(%Entry{kind: :reopened} = entry, _snapshot, _now),
    do: MarkReopened.call(entry.sandbox_id)

  defp apply_effect(%Entry{}, _snapshot, _now), do: :ok

  defp move_ownership(repository, transfer, now) do
    case TransferOwnership.call(
           transfer.sandbox_id,
           transfer.from_user_id,
           transfer.to_user_id,
           now
         ) do
      :ok ->
        :ok

      {:error, :owner_changed} ->
        :ok = repository.resolve(transfer.id, :cancelled, now)
        {:error, :owner_changed}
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
