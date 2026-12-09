defmodule OpenSbc.Technologies.Infrastructure.Admin.EctoAdminTechnologySuggestionRepository do
  @moduledoc false

  @behaviour OpenSbc.Technologies.Application.Admin.AdminTechnologySuggestionRepository

  import Ecto.Query

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Directory.Infrastructure.SandboxRecord
  alias OpenSbc.Repo

  alias OpenSbc.Technologies.Infrastructure.{
    AssignmentRecord,
    CategoryRecord,
    SuggestionRecord,
    SuggestionVoteRecord,
    TechnologyRecord
  }

  @impl true
  def list(status, offset, limit) do
    votes =
      from v in SuggestionVoteRecord,
        group_by: v.suggestion_id,
        select: %{suggestion_id: v.suggestion_id, count: count()}

    from(s in SuggestionRecord,
      join: sandbox in SandboxRecord,
      on: sandbox.id == s.sandbox_id,
      join: u in UserRecord,
      on: u.id == s.user_id,
      left_join: t in TechnologyRecord,
      on: t.id == s.technology_id,
      left_join: match in TechnologyRecord,
      on: match.slug == s.proposed_slug,
      left_join: c in CategoryRecord,
      on: c.id == s.category_id,
      left_join: resolved in TechnologyRecord,
      on: resolved.id == s.resolved_technology_id,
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
        status: s.status,
        note: s.note,
        source_url: s.source_url,
        decline_reason: s.decline_reason,
        proposed_name: s.proposed_name,
        proposed_slug: s.proposed_slug,
        inserted_at: s.inserted_at,
        reviewed_at: s.reviewed_at,
        votes: coalesce(vc.count, 0),
        reviewer: r.username,
        author: %{id: u.id, username: u.username},
        sandbox: %{id: sandbox.id, slug: sandbox.slug, name: sandbox.name},
        technology: t.name,
        slug_match: match.name,
        category_id: s.category_id,
        category: c.name,
        resolved: resolved.name
      }
    )
    |> filter_status(status)
    |> Repo.all()
  end

  @impl true
  def transaction(function), do: Repo.transact(function, mode: :immediate)

  @impl true
  def suggestion(id) do
    case Repo.get(SuggestionRecord, id) do
      nil ->
        {:error, :not_found}

      suggestion ->
        {:ok,
         %{
           id: suggestion.id,
           sandbox_id: suggestion.sandbox_id,
           technology_id: suggestion.technology_id,
           proposed_name: suggestion.proposed_name,
           proposed_slug: suggestion.proposed_slug,
           category_id: suggestion.category_id,
           status: suggestion.status
         }}
    end
  end

  @impl true
  def category_exists?(id), do: Repo.exists?(from c in CategoryRecord, where: c.id == ^id)

  @impl true
  def technology_by_slug(slug) do
    Repo.one(from t in TechnologyRecord, where: t.slug == ^slug, select: t.id)
  end

  @impl true
  def insert_technology(name, slug, icon_media_id, actor_id) do
    now = DateTime.utc_now(:second)

    Repo.insert_all(
      TechnologyRecord,
      [
        %{
          name: name,
          slug: slug,
          icon_media_id: icon_media_id,
          created_by_id: actor_id,
          inserted_at: now,
          updated_at: now
        }
      ],
      on_conflict: :nothing
    )

    {:ok, Repo.one!(from t in TechnologyRecord, where: t.slug == ^slug, select: t.id)}
  end

  @impl true
  def link_category(technology_id, category_id) do
    Repo.insert_all(
      "technology_category_links",
      [%{technology_id: technology_id, category_id: category_id}],
      on_conflict: :nothing
    )

    :ok
  end

  @impl true
  def assign(sandbox_id, technology_id, category_id, actor_id) do
    Repo.insert_all(
      AssignmentRecord,
      [
        %{
          sandbox_id: sandbox_id,
          technology_id: technology_id,
          category_id: category_id,
          assigned_by_id: actor_id,
          inserted_at: DateTime.utc_now(:second)
        }
      ],
      on_conflict: :nothing
    )

    :ok
  end

  @impl true
  def mark_approved(id, technology_id, category_id, actor_id, now) do
    Repo.update_all(from(s in SuggestionRecord, where: s.id == ^id),
      set: [
        status: "approved",
        resolved_technology_id: technology_id,
        category_id: category_id,
        reviewed_by_id: actor_id,
        reviewed_at: now,
        updated_at: now
      ]
    )

    :ok
  end

  @impl true
  def decline(id, reason, actor_id, now) do
    query = from s in SuggestionRecord, where: s.id == ^id and s.status == "pending"

    case Repo.update_all(query,
           set: [
             status: "declined",
             decline_reason: reason,
             reviewed_by_id: actor_id,
             reviewed_at: now,
             updated_at: now
           ]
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
end
