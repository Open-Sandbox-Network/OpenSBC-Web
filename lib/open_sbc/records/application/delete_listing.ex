defmodule OpenSbc.Records.Application.DeleteListing do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Application.Listings.{CaptureListingSnapshot, ListingDeletionRepository}
  alias OpenSbc.Directory.Domain.Listings.ListingDeletion
  alias OpenSbc.Records.Application.{AppendEntry, DraftDeletion, SnapshotRepository}
  alias OpenSbc.Records.Domain.Entry

  @spec call(Viewer.t(), pos_integer(), AppendEntry.content(), DateTime.t()) ::
          {:ok, Entry.t()}
          | {:error, :not_found | :forbidden | {:invalid, [{atom(), String.t()}]}}
  def call(%Viewer{} = viewer, sandbox_id, %{kind: :deleted} = content, %DateTime{} = now) do
    repository = ListingDeletionRepository.impl()

    repository.transaction(fn ->
      with {:ok, sandbox} <- FetchSandboxSummary.call(sandbox_id, viewer),
           :ok <- ListingDeletion.authorize(sandbox),
           nil <- DraftDeletion.refusal(sandbox, now),
           {:ok, snapshot} <- CaptureListingSnapshot.call(sandbox.id),
           {:ok, entry} <- AppendEntry.call(sandbox.id, content, now),
           :ok <- SnapshotRepository.impl().save(entry.id, snapshot),
           :ok <- repository.delete(sandbox.id) do
        {:ok, entry}
      else
        message when is_binary(message) -> {:error, {:invalid, [name: message]}}
        error -> error
      end
    end)
  end
end
