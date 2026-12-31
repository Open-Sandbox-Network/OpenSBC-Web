defmodule OpenSbc.Accounts.Infrastructure.Admin.EctoAdminUserRepository do
  @moduledoc false

  @behaviour OpenSbc.Accounts.Application.Admin.AdminUserRepository

  import Ecto.Query
  import OpenSbc.Directory.Infrastructure.Admin.TextMatch

  require OpenSbc.Search.Infrastructure.FullText

  alias OpenSbc.Accounts.Domain.Admin.UserFilters
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Search.Infrastructure.FullText
  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Directory.Infrastructure.{ClaimRecord, OwnerRecord, SandboxRecord}
  alias OpenSbc.Media.Infrastructure.MediaRecord
  alias OpenSbc.Repo

  @claims_limit 20

  @impl true
  def search(%UserFilters{} = filters, offset, limit) do
    owned =
      from o in OwnerRecord,
        where: o.active,
        group_by: o.user_id,
        select: %{user_id: o.user_id, count: count()}

    from(u in UserRecord,
      left_join: m in MediaRecord,
      on: m.id == u.avatar_media_id,
      left_join: oc in subquery(owned),
      on: oc.user_id == u.id,
      offset: ^offset,
      limit: ^limit,
      select: %{
        id: u.id,
        username: u.username,
        display_name: u.display_name,
        role: u.role,
        initiative_member: u.initiative_member,
        suggestions_banned: u.suggestions_banned,
        inserted_at: u.inserted_at,
        avatar_file: coalesce(m.display_file, m.original_file),
        owned: coalesce(oc.count, 0)
      }
    )
    |> filter_query(filters.query)
    |> filter_role(filters.role)
    |> filter_flag(filters.initiative_member, :initiative_member)
    |> filter_flag(filters.suggestions_banned, :suggestions_banned)
    |> sort_query(filters.sort)
    |> Repo.all()
    |> Enum.map(&%{&1 | role: Viewer.role_from_string(&1.role)})
  end

  @impl true
  def detail(id) do
    query =
      from u in UserRecord,
        left_join: m in MediaRecord,
        on: m.id == u.avatar_media_id,
        where: u.id == ^id,
        select: {u, coalesce(m.display_file, m.original_file)}

    case Repo.one(query) do
      nil ->
        {:error, :not_found}

      {user, avatar_file} ->
        {:ok,
         %{
           id: user.id,
           username: user.username,
           display_name: user.display_name,
           role: Viewer.role_from_string(user.role),
           initiative_member: user.initiative_member,
           suggestions_banned: user.suggestions_banned,
           listing_limit: user.listing_limit,
           inserted_at: user.inserted_at,
           avatar_file: avatar_file,
           sandboxes: owned_sandboxes(id),
           claims: claims(id)
         }}
    end
  end

  @impl true
  def target(id) do
    query =
      from u in UserRecord,
        where: u.id == ^id,
        select: %{id: u.id, username: u.username, role: u.role}

    case Repo.one(query) do
      nil -> {:error, :not_found}
      target -> {:ok, %{target | role: Viewer.role_from_string(target.role)}}
    end
  end

  @impl true
  def update(id, flags) do
    changes = Map.to_list(flags) ++ [updated_at: DateTime.utc_now(:second)]

    case Repo.update_all(from(u in UserRecord, where: u.id == ^id), set: changes) do
      {0, _rows} -> {:error, :not_found}
      {_count, _rows} -> :ok
    end
  end

  @impl true
  def removal_summary(id) do
    %{
      sandboxes_owned: tally(from o in OwnerRecord, where: o.user_id == ^id and o.active),
      reviews: tally(from r in "reviews", where: r.user_id == ^id),
      comments: tally(from c in "sandbox_comments", where: c.user_id == ^id),
      updates: tally(from x in "sandbox_updates", where: x.author_id == ^id),
      update_comments: tally(from x in "update_comments", where: x.author_id == ^id),
      jobs: tally(from x in "sandbox_jobs", where: x.author_id == ^id),
      suggestions: tally(from x in "sandbox_suggestions", where: x.user_id == ^id),
      technology_suggestions: tally(from x in "technology_suggestions", where: x.user_id == ^id),
      claims: tally(from x in ClaimRecord, where: x.user_id == ^id),
      vouches: tally(from x in "user_vouches", where: x.voucher_id == ^id or x.vouched_id == ^id),
      source_links: tally(from x in "user_source_links", where: x.user_id == ^id)
    }
  end

  @impl true
  def delete(id) do
    case Repo.delete_all(from u in UserRecord, where: u.id == ^id) do
      {0, _rows} -> {:error, :not_found}
      {_count, _rows} -> :ok
    end
  end

  defp filter_query(query, ""), do: query

  defp filter_query(query, term) do
    case FullText.phrase(term) do
      {:indexed, phrase} ->
        where(query, [u], FullText.indexed(u.id, "user_search", ^phrase))

      {:scan, needle} ->
        where(
          query,
          [u],
          contains_text(u.username, ^needle) or contains_text(u.display_name, ^needle)
        )
    end
  end

  defp filter_role(query, "all"), do: query
  defp filter_role(query, role), do: where(query, [u], u.role == ^role)

  defp filter_flag(query, "all", _column), do: query
  defp filter_flag(query, "yes", column), do: where(query, [u], field(u, ^column) == true)
  defp filter_flag(query, "no", column), do: where(query, [u], field(u, ^column) == false)

  defp sort_query(query, "role") do
    order_by(query, [u],
      asc: fragment("CASE ? WHEN 'owner' THEN 0 WHEN 'admin' THEN 1 ELSE 2 END", u.role),
      asc: u.username,
      asc: u.id
    )
  end

  defp sort_query(query, "username_asc"), do: order_by(query, [u], asc: u.username, asc: u.id)
  defp sort_query(query, "username_desc"), do: order_by(query, [u], desc: u.username, desc: u.id)
  defp sort_query(query, "joined_desc"), do: order_by(query, [u], desc: u.inserted_at, desc: u.id)
  defp sort_query(query, "joined_asc"), do: order_by(query, [u], asc: u.inserted_at, asc: u.id)

  defp sort_query(query, "sandboxes_desc") do
    order_by(query, [u, _m, oc], desc: coalesce(oc.count, 0), asc: u.username, asc: u.id)
  end

  defp sort_query(query, "sandboxes_asc") do
    order_by(query, [u, _m, oc], asc: coalesce(oc.count, 0), asc: u.username, asc: u.id)
  end

  defp owned_sandboxes(user_id) do
    Repo.all(
      from o in OwnerRecord,
        join: s in SandboxRecord,
        on: s.id == o.sandbox_id,
        where: o.user_id == ^user_id and o.active,
        order_by: [asc: s.name, asc: s.id],
        select: %{
          id: s.id,
          slug: s.slug,
          name: s.name,
          published: s.published,
          publishing_suspended: o.publishing_suspended
        }
    )
  end

  defp claims(user_id) do
    Repo.all(
      from c in ClaimRecord,
        join: s in SandboxRecord,
        on: s.id == c.sandbox_id,
        where: c.user_id == ^user_id,
        order_by: [desc: c.inserted_at, desc: c.id],
        limit: ^@claims_limit,
        select: %{
          id: c.id,
          status: c.status,
          message: c.message,
          inserted_at: c.inserted_at,
          sandbox: %{id: s.id, slug: s.slug, name: s.name}
        }
    )
  end

  defp tally(query), do: Repo.aggregate(query, :count)
end
