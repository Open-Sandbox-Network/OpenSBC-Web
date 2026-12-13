defmodule OpenSbc.Records.Infrastructure.EctoDraftRepository do
  @moduledoc false

  @behaviour OpenSbc.Records.Application.DraftRepository

  import Ecto.Query

  alias OpenSbc.Records.Domain.Draft
  alias OpenSbc.Records.Infrastructure.RecordDraftRecord
  alias OpenSbc.Repo

  @actions %{
    "entry" => :entry,
    "suggestion" => :suggestion,
    "transfer_start" => :transfer_start,
    "transfer_accept" => :transfer_accept,
    "delete" => :delete
  }

  @impl true
  def save(%Draft{} = draft) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)
    Repo.delete_all(from d in RecordDraftRecord, where: d.expires_at < ^now)

    Repo.insert!(%RecordDraftRecord{
      token_digest: draft.token_digest,
      user_id: draft.user_id,
      sandbox_id: draft.sandbox_id,
      action: Atom.to_string(draft.action),
      content: JSON.encode!(draft.content),
      expires_at: DateTime.truncate(draft.expires_at, :second)
    })

    :ok
  end

  @impl true
  def fetch(token_digest) do
    case Repo.get(RecordDraftRecord, token_digest) do
      nil ->
        nil

      record ->
        %Draft{
          token_digest: record.token_digest,
          user_id: record.user_id,
          sandbox_id: record.sandbox_id,
          action: Map.fetch!(@actions, record.action),
          content: JSON.decode!(record.content),
          expires_at: record.expires_at
        }
    end
  end

  @impl true
  def delete(token_digest) do
    Repo.delete_all(from d in RecordDraftRecord, where: d.token_digest == ^token_digest)
    :ok
  end
end
