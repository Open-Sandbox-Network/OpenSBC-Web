defmodule OpenSbc.Profiles.Infrastructure.EctoProfileRepository do
  @moduledoc false

  @behaviour OpenSbc.Profiles.Application.ProfileRepository

  import Ecto.Query

  require OpenSbc.Search.Infrastructure.FullText

  alias OpenSbc.Accounts.Infrastructure.{DiscordLinkRecord, UserRecord}
  alias OpenSbc.Search.Infrastructure.FullText
  alias OpenSbc.Directory.Infrastructure.{OwnerRecord, SandboxRecord}
  alias OpenSbc.Media.Infrastructure.MediaRecord
  alias OpenSbc.Profiles.Domain.{PeopleFilters, Profile}
  alias OpenSbc.Profiles.Infrastructure.{SandboxProfileRecord, VouchRecord}
  alias OpenSbc.Repo
  alias OpenSbc.Reviews.Infrastructure.ReviewRecord

  @owned_sandbox_limit 100
  @sandbox_entry_limit 200

  @impl true
  def profile_by_username(username) do
    query =
      from u in UserRecord,
        left_join: avatar in MediaRecord,
        on: avatar.id == u.avatar_media_id,
        left_join: banner in MediaRecord,
        on: banner.id == u.banner_media_id,
        left_join: discord in DiscordLinkRecord,
        on: discord.user_id == u.id,
        where: u.username == ^username,
        select: %{
          id: u.id,
          username: u.username,
          display_name: u.display_name,
          bio: u.bio,
          initiative_member: u.initiative_member,
          joined_at: u.inserted_at,
          avatar_file: coalesce(avatar.display_file, avatar.original_file),
          banner_file: coalesce(banner.display_file, banner.original_file),
          discord_name: coalesce(discord.discord_global_name, discord.discord_username)
        }

    case Repo.one(query) do
      nil -> {:error, :not_found}
      row -> {:ok, struct!(Profile, row)}
    end
  end

  @impl true
  def joined_at(user_id) do
    Repo.one(from u in UserRecord, where: u.id == ^user_id, select: u.inserted_at)
  end

  @impl true
  def owned_sandboxes(user_id, include_hidden) do
    from(o in OwnerRecord,
      join: s in SandboxRecord,
      as: :sandbox,
      on: s.id == o.sandbox_id,
      left_join: icon in MediaRecord,
      on: icon.id == s.icon_media_id,
      where: o.user_id == ^user_id and o.active,
      order_by: [asc: s.name, asc: s.id],
      limit: @owned_sandbox_limit,
      select: %{
        id: s.id,
        slug: s.slug,
        name: s.name,
        published: s.published,
        icon_file: coalesce(icon.display_file, icon.original_file)
      }
    )
    |> visible(include_hidden)
    |> Repo.all()
  end

  @impl true
  def sandbox_entries(user_id, include_hidden) do
    from(p in SandboxProfileRecord,
      join: s in SandboxRecord,
      as: :sandbox,
      on: s.id == p.sandbox_id,
      left_join: icon in MediaRecord,
      on: icon.id == s.icon_media_id,
      where: p.user_id == ^user_id,
      where: p.favourite or not is_nil(p.sandbox_username) or not is_nil(p.profile_url),
      order_by: [desc: p.favourite, asc: s.name, asc: s.id],
      limit: @sandbox_entry_limit,
      select: %{
        favourite: p.favourite,
        sandbox_username: p.sandbox_username,
        profile_url: p.profile_url,
        sandbox: %{
          id: s.id,
          slug: s.slug,
          name: s.name,
          published: s.published,
          icon_file: coalesce(icon.display_file, icon.original_file)
        }
      }
    )
    |> visible(include_hidden)
    |> Repo.all()
  end

  @impl true
  def written_reviews(user_id, limit, include_hidden) do
    base =
      from(r in ReviewRecord,
        join: s in SandboxRecord,
        as: :sandbox,
        on: s.id == r.sandbox_id,
        where: r.user_id == ^user_id and not is_nil(r.body)
      )
      |> visible(include_hidden)

    reviews =
      base
      |> join(:left, [sandbox: s], icon in MediaRecord, on: icon.id == s.icon_media_id, as: :icon)
      |> order_by([r], desc: r.written_at, desc: r.id)
      |> limit(^limit)
      |> select([r, sandbox: s, icon: icon], %{
        id: r.id,
        rating: r.rating,
        title: r.title,
        excerpt: fragment("substr(?, 1, 400)", r.body),
        written_at: r.written_at,
        sandbox: %{
          id: s.id,
          slug: s.slug,
          name: s.name,
          published: s.published,
          icon_file: coalesce(icon.display_file, icon.original_file)
        }
      })
      |> Repo.all()

    {reviews, Repo.aggregate(base, :count)}
  end

  @impl true
  def editable_profile(user_id) do
    query =
      from u in UserRecord,
        left_join: avatar in MediaRecord,
        on: avatar.id == u.avatar_media_id,
        left_join: banner in MediaRecord,
        on: banner.id == u.banner_media_id,
        where: u.id == ^user_id,
        select: %{
          display_name: u.display_name,
          bio: u.bio,
          avatar_file: coalesce(avatar.display_file, avatar.original_file),
          banner_file: coalesce(banner.display_file, banner.original_file)
        }

    case Repo.one(query) do
      nil -> {:error, :not_found}
      editable -> {:ok, editable}
    end
  end

  @impl true
  def owned_sandbox_icons(user_id) do
    Repo.all(
      from o in OwnerRecord,
        join: s in SandboxRecord,
        on: s.id == o.sandbox_id,
        join: icon in MediaRecord,
        on: icon.id == s.icon_media_id,
        where: o.user_id == ^user_id and o.active,
        order_by: [asc: s.name, asc: s.id],
        limit: @owned_sandbox_limit,
        select: %{
          id: s.id,
          name: s.name,
          icon_file: coalesce(icon.display_file, icon.original_file)
        }
    )
  end

  @impl true
  def owned_sandbox_icon(user_id, sandbox_id) do
    query =
      from o in OwnerRecord,
        join: s in SandboxRecord,
        on: s.id == o.sandbox_id,
        where: o.user_id == ^user_id and o.sandbox_id == ^sandbox_id and o.active,
        where: not is_nil(s.icon_media_id),
        select: s.icon_media_id

    case Repo.one(query) do
      nil -> {:error, :not_found}
      media_id -> {:ok, media_id}
    end
  end

  @impl true
  def update_profile(user_id, changes) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)

    fields =
      changes
      |> Map.take([:display_name, :bio, :avatar_media_id, :banner_media_id])
      |> Map.to_list()

    from(u in UserRecord, where: u.id == ^user_id)
    |> Repo.update_all(set: [{:updated_at, now} | fields])

    :ok
  end

  @impl true
  def search_people(%PeopleFilters{} = filters, offset, limit) do
    base =
      from(u in UserRecord, as: :user)
      |> matching(filters.query)
      |> filter_initiative(filters.initiative)

    vouches =
      from v in VouchRecord,
        group_by: v.vouched_id,
        select: %{vouched_id: v.vouched_id, count: count()}

    rows =
      base
      |> join(:left, [user: u], avatar in MediaRecord,
        as: :avatar,
        on: avatar.id == u.avatar_media_id
      )
      |> join(:left, [user: u], vc in subquery(vouches),
        as: :vouch_counts,
        on: vc.vouched_id == u.id
      )
      |> sort_people(filters.sort)
      |> offset(^offset)
      |> limit(^limit)
      |> select([user: u, avatar: avatar, vouch_counts: vc], %{
        id: u.id,
        username: u.username,
        display_name: u.display_name,
        bio: u.bio,
        initiative_member: u.initiative_member,
        avatar_file: coalesce(avatar.display_file, avatar.original_file),
        vouch_count: coalesce(vc.count, 0)
      })
      |> Repo.all()

    {rows, Repo.aggregate(base, :count)}
  end

  defp matching(query, ""), do: query

  defp matching(query, text) do
    case FullText.phrase(text) do
      {:indexed, phrase} ->
        where(query, [user: u], FullText.indexed(u.id, "user_search", ^phrase))

      {:scan, needle} ->
        pattern = "%" <> escape_like(needle) <> "%"

        where(
          query,
          [user: u],
          fragment("lower(?) LIKE ? ESCAPE '\\'", u.username, ^pattern) or
            fragment("lower(?) LIKE ? ESCAPE '\\'", u.display_name, ^pattern)
        )
    end
  end

  defp escape_like(text) do
    String.replace(text, ["\\", "%", "_"], fn character -> "\\" <> character end)
  end

  defp filter_initiative(query, "all"), do: query
  defp filter_initiative(query, "yes"), do: where(query, [user: u], u.initiative_member == true)
  defp filter_initiative(query, "no"), do: where(query, [user: u], u.initiative_member == false)

  defp sort_people(query, "name_asc") do
    order_by(query, [user: u],
      asc: fragment("coalesce(?, ?) COLLATE NOCASE", u.display_name, u.username),
      asc: u.id
    )
  end

  defp sort_people(query, "name_desc") do
    order_by(query, [user: u],
      desc: fragment("coalesce(?, ?) COLLATE NOCASE", u.display_name, u.username),
      desc: u.id
    )
  end

  defp sort_people(query, "newest") do
    order_by(query, [user: u], desc: u.inserted_at, desc: u.id)
  end

  defp sort_people(query, "oldest") do
    order_by(query, [user: u], asc: u.inserted_at, asc: u.id)
  end

  defp sort_people(query, "most_vouches") do
    order_by(query, [user: u, vouch_counts: vc],
      desc: coalesce(vc.count, 0),
      asc: fragment("coalesce(?, ?) COLLATE NOCASE", u.display_name, u.username),
      asc: u.id
    )
  end

  defp visible(query, true), do: query
  defp visible(query, false), do: where(query, [sandbox: s], s.published)
end
