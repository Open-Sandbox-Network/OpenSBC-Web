defmodule OpenSbc.Community.Infrastructure.EctoSuggestionRepository do
  @moduledoc false

  @behaviour OpenSbc.Community.Application.SuggestionRepository

  import Ecto.Query

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Community.Infrastructure.{SuggestionRecord, SuggestionVoteRecord}
  alias OpenSbc.Repo

  @impl true
  def pending(sandbox_id, viewer_id, row_offset, row_limit) do
    viewer_id = viewer_id || 0

    suggestion_query()
    |> where([suggestion: s], s.sandbox_id == ^sandbox_id and s.status == "pending")
    |> order_by([suggestion: s],
      desc: fragment("(SELECT count(*) FROM suggestion_votes v WHERE v.suggestion_id = ?)", s.id),
      desc: s.inserted_at,
      desc: s.id
    )
    |> select_merge([suggestion: s], %{
      voted:
        fragment(
          "EXISTS (SELECT 1 FROM suggestion_votes v WHERE v.suggestion_id = ? AND v.user_id = ?)",
          s.id,
          ^viewer_id
        )
    })
    |> offset(^row_offset)
    |> limit(^row_limit)
    |> Repo.all()
    |> Enum.map(&%{&1 | voted: &1.voted == 1})
  end

  @impl true
  def recently_decided(sandbox_id, since, row_limit) do
    suggestion_query()
    |> where(
      [suggestion: s],
      s.sandbox_id == ^sandbox_id and s.status in ["approved", "declined"] and
        s.reviewed_at >= ^since
    )
    |> order_by([suggestion: s], desc: s.reviewed_at, desc: s.id)
    |> limit(^row_limit)
    |> Repo.all()
    |> Enum.map(&Map.put(&1, :voted, false))
  end

  @impl true
  def fetch(id) do
    query =
      from s in SuggestionRecord,
        where: s.id == ^id,
        select: %{id: s.id, sandbox_id: s.sandbox_id, status: s.status}

    case Repo.one(query) do
      nil -> {:error, :not_found}
      suggestion -> {:ok, suggestion}
    end
  end

  @impl true
  def insert(attributes) do
    record = Repo.insert!(struct(SuggestionRecord, Map.put(attributes, :status, "pending")))
    {:ok, record.id}
  end

  @impl true
  def add_vote(suggestion_id, user_id) do
    Repo.insert!(%SuggestionVoteRecord{suggestion_id: suggestion_id, user_id: user_id},
      on_conflict: :nothing
    )

    :ok
  end

  @impl true
  def remove_vote(suggestion_id, user_id) do
    Repo.delete_all(
      from v in SuggestionVoteRecord,
        where: v.suggestion_id == ^suggestion_id and v.user_id == ^user_id
    )

    :ok
  end

  defp suggestion_query do
    from s in SuggestionRecord,
      as: :suggestion,
      join: u in UserRecord,
      on: u.id == s.user_id,
      select: %{
        id: s.id,
        title: s.title,
        details: s.details,
        source_url: s.source_url,
        status: s.status,
        inserted_at: s.inserted_at,
        reviewed_at: s.reviewed_at,
        author_username: u.username,
        author_name: fragment("coalesce(nullif(?, ''), ?)", u.display_name, u.username),
        votes:
          fragment("(SELECT count(*) FROM suggestion_votes v WHERE v.suggestion_id = ?)", s.id)
      }
  end
end
