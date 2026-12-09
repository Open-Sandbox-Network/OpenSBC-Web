defmodule OpenSbc.Technologies.Infrastructure.EctoSuggestionRepository do
  @moduledoc false

  @behaviour OpenSbc.Technologies.Application.SuggestionRepository

  import Ecto.Query

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Repo
  alias OpenSbc.Technologies.Domain.Suggestion

  alias OpenSbc.Technologies.Infrastructure.{
    CategoryRecord,
    SuggestionRecord,
    SuggestionVoteRecord,
    TechnologyRecord
  }

  @impl true
  def list_open(sandbox_id, viewer_id, limit) do
    vote_totals =
      from vote in SuggestionVoteRecord,
        group_by: vote.suggestion_id,
        select: %{suggestion_id: vote.suggestion_id, total: count(vote.user_id)}

    rows =
      Repo.all(
        from suggestion in SuggestionRecord,
          join: user in UserRecord,
          on: user.id == suggestion.user_id,
          left_join: technology in TechnologyRecord,
          on: technology.id == suggestion.technology_id,
          left_join: resolved in TechnologyRecord,
          on: resolved.id == suggestion.resolved_technology_id,
          left_join: category in CategoryRecord,
          on: category.id == suggestion.category_id,
          left_join: votes in subquery(vote_totals),
          on: votes.suggestion_id == suggestion.id,
          where:
            suggestion.sandbox_id == ^sandbox_id and
              suggestion.status in ["pending", "approved"],
          order_by: [
            desc: fragment("? = 'approved'", suggestion.status),
            desc: coalesce(votes.total, 0),
            desc: suggestion.inserted_at,
            desc: suggestion.id
          ],
          limit: ^limit,
          select: %{
            id: suggestion.id,
            technology_name: coalesce(technology.name, resolved.name),
            technology_slug: coalesce(technology.slug, resolved.slug),
            proposed_name: suggestion.proposed_name,
            category_name: category.name,
            note: suggestion.note,
            status: suggestion.status,
            username: user.username,
            suggested_at: suggestion.inserted_at,
            vote_count: coalesce(votes.total, 0)
          }
      )

    voted = voted_by(viewer_id, Enum.map(rows, & &1.id))

    Enum.map(rows, fn row ->
      struct(Suggestion, Map.put(row, :viewer_voted, MapSet.member?(voted, row.id)))
    end)
  end

  @impl true
  def latest_at(user_id) do
    Repo.one(
      from suggestion in SuggestionRecord,
        where: suggestion.user_id == ^user_id,
        order_by: [desc: suggestion.inserted_at],
        limit: 1,
        select: suggestion.inserted_at
    )
  end

  @impl true
  def insert(new_suggestion) do
    SuggestionRecord
    |> struct(new_suggestion)
    |> Repo.insert!()

    :ok
  end

  @impl true
  def fetch_state(id) do
    case Repo.one(
           from suggestion in SuggestionRecord,
             where: suggestion.id == ^id,
             select: %{sandbox_id: suggestion.sandbox_id, status: suggestion.status}
         ) do
      nil -> {:error, :not_found}
      state -> {:ok, state}
    end
  end

  @impl true
  def add_vote(suggestion_id, user_id) do
    Repo.insert_all(
      SuggestionVoteRecord,
      [
        %{
          suggestion_id: suggestion_id,
          user_id: user_id,
          inserted_at: DateTime.utc_now() |> DateTime.truncate(:second)
        }
      ],
      on_conflict: :nothing
    )

    :ok
  end

  @impl true
  def remove_vote(suggestion_id, user_id) do
    Repo.delete_all(
      from vote in SuggestionVoteRecord,
        where: vote.suggestion_id == ^suggestion_id and vote.user_id == ^user_id
    )

    :ok
  end

  defp voted_by(nil, _suggestion_ids), do: MapSet.new()
  defp voted_by(_viewer_id, []), do: MapSet.new()

  defp voted_by(viewer_id, suggestion_ids) do
    Repo.all(
      from vote in SuggestionVoteRecord,
        where: vote.user_id == ^viewer_id and vote.suggestion_id in ^suggestion_ids,
        select: vote.suggestion_id
    )
    |> MapSet.new()
  end
end
