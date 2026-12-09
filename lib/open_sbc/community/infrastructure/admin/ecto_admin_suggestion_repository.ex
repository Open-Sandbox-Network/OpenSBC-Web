defmodule OpenSbc.Community.Infrastructure.Admin.EctoAdminSuggestionRepository do
  @moduledoc false

  @behaviour OpenSbc.Community.Application.Admin.AdminSuggestionRepository

  import Ecto.Query
  import OpenSbc.Directory.Infrastructure.Admin.TextMatch

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Community.Infrastructure.{SuggestionRecord, SuggestionVoteRecord}
  alias OpenSbc.Directory.Infrastructure.SandboxRecord
  alias OpenSbc.Repo

  @impl true
  def list(status, query, offset, limit) do
    votes =
      from v in SuggestionVoteRecord,
        group_by: v.suggestion_id,
        select: %{suggestion_id: v.suggestion_id, count: count()}

    from(s in SuggestionRecord,
      join: sandbox in SandboxRecord,
      on: sandbox.id == s.sandbox_id,
      join: u in UserRecord,
      on: u.id == s.user_id,
      left_join: r in UserRecord,
      on: r.id == s.reviewed_by_id,
      left_join: vc in subquery(votes),
      on: vc.suggestion_id == s.id,
      order_by: [
        asc: fragment("CASE WHEN ? = 'pending' THEN 0 ELSE 1 END", s.status),
        desc: coalesce(vc.count, 0),
        asc: s.inserted_at,
        asc: s.id
      ],
      offset: ^offset,
      limit: ^limit,
      select: %{
        id: s.id,
        title: s.title,
        details: s.details,
        source_url: s.source_url,
        status: s.status,
        votes: coalesce(vc.count, 0),
        inserted_at: s.inserted_at,
        reviewed_at: s.reviewed_at,
        reviewer: r.username,
        sandbox: %{id: sandbox.id, slug: sandbox.slug, name: sandbox.name},
        user: %{id: u.id, username: u.username}
      }
    )
    |> filter_status(status)
    |> filter_query(query)
    |> Repo.all()
  end

  @impl true
  def decide(id, status, actor_id, now) do
    query = from s in SuggestionRecord, where: s.id == ^id and s.status == "pending"

    case Repo.update_all(query,
           set: [status: status, reviewed_by_id: actor_id, reviewed_at: now, updated_at: now]
         ) do
      {0, _rows} ->
        if Repo.exists?(from s in SuggestionRecord, where: s.id == ^id),
          do: {:error, :not_pending},
          else: {:error, :not_found}

      {_count, _rows} ->
        :ok
    end
  end

  defp filter_status(query, "all"), do: query
  defp filter_status(query, status), do: where(query, [s], s.status == ^status)

  defp filter_query(query, ""), do: query

  defp filter_query(query, term) do
    where(
      query,
      [s, sandbox, u],
      contains_text(s.title, ^term) or contains_text(s.details, ^term) or
        contains_text(sandbox.name, ^term) or contains_text(u.username, ^term)
    )
  end
end
