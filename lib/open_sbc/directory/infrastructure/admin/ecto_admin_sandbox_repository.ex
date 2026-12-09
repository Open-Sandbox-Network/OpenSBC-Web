defmodule OpenSbc.Directory.Infrastructure.Admin.EctoAdminSandboxRepository do
  @moduledoc false

  @behaviour OpenSbc.Directory.Application.Admin.AdminSandboxRepository

  import Ecto.Query

  require OpenSbc.Search.Infrastructure.FullText

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Search.Infrastructure.FullText
  alias OpenSbc.Directory.Domain.Admin.SandboxFilters
  alias OpenSbc.Directory.Infrastructure.Admin.ListingWrites

  alias OpenSbc.Directory.Infrastructure.{
    EditHistoryRecord,
    OwnerRecord,
    SandboxRecord,
    ScreenshotRecord
  }

  alias OpenSbc.Media.Infrastructure.MediaRecord
  alias OpenSbc.Repo

  @history_limit 50

  @sandbox_fields [
    :id,
    :slug,
    :name,
    :description,
    :tags,
    :website_url,
    :website_status,
    :client_status,
    :dimension,
    :access_stage,
    :notice,
    :community_notice,
    :discord_invite,
    :community_url,
    :published,
    :locked,
    :inserted_at
  ]

  @impl true
  def list(%SandboxFilters{} = filters, offset, limit) do
    from(s in SandboxRecord,
      left_join: icon in MediaRecord,
      on: icon.id == s.icon_media_id,
      left_join: o in OwnerRecord,
      on: o.sandbox_id == s.id and o.active,
      left_join: u in UserRecord,
      on: u.id == o.user_id,
      order_by: [asc: s.name, asc: s.id],
      offset: ^offset,
      limit: ^limit,
      select: %{
        id: s.id,
        slug: s.slug,
        name: s.name,
        website_status: s.website_status,
        client_status: s.client_status,
        access_stage: s.access_stage,
        notice: s.notice,
        published: s.published,
        locked: s.locked,
        icon_file: coalesce(icon.display_file, icon.original_file),
        owner_username: u.username
      }
    )
    |> filter_query(filters.query)
    |> filter_status(filters.status)
    |> filter_access(filters.access)
    |> filter_notice(filters.notice)
    |> Repo.all()
  end

  @impl true
  def editor(id) do
    query =
      from s in SandboxRecord,
        left_join: icon in MediaRecord,
        on: icon.id == s.icon_media_id,
        left_join: banner in MediaRecord,
        on: banner.id == s.banner_media_id,
        where: s.id == ^id,
        select:
          {s, coalesce(icon.display_file, icon.original_file),
           coalesce(banner.display_file, banner.original_file)}

    case Repo.one(query) do
      nil ->
        {:error, :not_found}

      {sandbox, icon_file, banner_file} ->
        {:ok,
         %{
           sandbox:
             sandbox
             |> Map.take(@sandbox_fields)
             |> Map.merge(%{icon_file: icon_file, banner_file: banner_file}),
           owner: owner(id),
           screenshots: screenshots(id),
           history: history(id),
           counts: counts(id)
         }}
    end
  end

  @impl true
  def name_taken?(name, nil), do: Repo.exists?(from s in SandboxRecord, where: s.name == ^name)

  def name_taken?(name, except_id) do
    Repo.exists?(from s in SandboxRecord, where: s.name == ^name and s.id != ^except_id)
  end

  @impl true
  def slug_taken?(slug), do: Repo.exists?(from s in SandboxRecord, where: s.slug == ^slug)

  @impl true
  def create(attrs, actor_id) do
    Repo.transact(
      fn ->
        sandbox = Repo.insert!(struct(SandboxRecord, attrs))
        :ok = ListingWrites.history(sandbox.id, "created", actor_id)
        {:ok, sandbox.id}
      end,
      mode: :immediate
    )
  end

  @impl true
  def update(id, changes, fields, actor_id) do
    Repo.transact(
      fn ->
        case Repo.get(SandboxRecord, id) do
          nil ->
            {:error, :not_found}

          record ->
            record |> Ecto.Changeset.change(changes) |> Repo.update!()
            :ok = ListingWrites.history(id, fields, actor_id)
            {:ok, id}
        end
      end,
      mode: :immediate
    )
    |> to_status()
  end

  @impl true
  def delete(id) do
    case Repo.get(SandboxRecord, id) do
      nil ->
        {:error, :not_found}

      record ->
        Repo.delete!(record)
        {:ok, record.name}
    end
  end

  @impl true
  def assign_owner(id, username, actor_id, now) do
    Repo.transact(
      fn ->
        with :ok <- sandbox_exists(id),
             {:ok, user} <- user_by_username(username) do
          :ok = ListingWrites.grant_owner(id, user.id, actor_id, assigned_at(id, user.id, now))
          :ok = ListingWrites.history(id, "owner", actor_id)
          {:ok, user.username}
        end
      end,
      mode: :immediate
    )
  end

  @impl true
  def remove_owner(id, actor_id) do
    Repo.transact(
      fn ->
        case Repo.get(OwnerRecord, id) do
          %OwnerRecord{active: true} = owner ->
            owner |> Ecto.Changeset.change(active: false) |> Repo.update!()
            :ok = ListingWrites.history(id, "owner", actor_id)
            {:ok, id}

          _missing ->
            missing_owner(id)
        end
      end,
      mode: :immediate
    )
    |> to_status()
  end

  @impl true
  def toggle_suspension(id) do
    case Repo.get(OwnerRecord, id) do
      %OwnerRecord{active: true} = owner ->
        suspended = not owner.publishing_suspended
        owner |> Ecto.Changeset.change(publishing_suspended: suspended) |> Repo.update!()
        {:ok, suspended}

      _missing ->
        missing_owner(id)
    end
  end

  @impl true
  def delete_screenshot(id, screenshot_id, actor_id) do
    Repo.transact(
      fn ->
        query =
          from sc in ScreenshotRecord, where: sc.id == ^screenshot_id and sc.sandbox_id == ^id

        case Repo.delete_all(query) do
          {0, _rows} ->
            {:error, :not_found}

          {_count, _rows} ->
            :ok = ListingWrites.history(id, "screenshot_removed", actor_id)
            {:ok, screenshot_id}
        end
      end,
      mode: :immediate
    )
    |> to_status()
  end

  defp filter_query(query, ""), do: query

  defp filter_query(query, term) do
    case FullText.phrase(term, ~w(name website_url website_status client_status)) do
      {:indexed, phrase} ->
        where(query, [s], FullText.indexed(s.id, "sandbox_search", ^phrase))

      {:scan, needle} ->
        where(
          query,
          [s],
          fragment(
            "instr(lower(? || ' ' || coalesce(?, '') || ' ' || ? || ' ' || ?), ?) > 0",
            s.name,
            s.website_url,
            s.website_status,
            s.client_status,
            ^needle
          )
        )
    end
  end

  defp filter_status(query, "all"), do: query

  defp filter_status(query, status) do
    where(
      query,
      [s],
      fragment(
        "CASE WHEN instr(lower(?), 'offline') > 0 THEN 'offline' WHEN instr(lower(?), 'online') > 0 THEN 'online' ELSE 'development' END",
        s.website_status,
        s.website_status
      ) == ^status
    )
  end

  defp filter_access(query, "all"), do: query
  defp filter_access(query, access), do: where(query, [s], s.access_stage == ^access)

  defp filter_notice(query, "all"), do: query
  defp filter_notice(query, notice), do: where(query, [s], s.notice == ^notice)

  defp owner(sandbox_id) do
    Repo.one(
      from o in OwnerRecord,
        join: u in UserRecord,
        on: u.id == o.user_id,
        left_join: a in UserRecord,
        on: a.id == o.assigned_by_id,
        where: o.sandbox_id == ^sandbox_id,
        select: %{
          user_id: o.user_id,
          username: u.username,
          display_name: u.display_name,
          active: o.active,
          publishing_suspended: o.publishing_suspended,
          assigned_at: o.assigned_at,
          assigned_by: a.username
        }
    )
  end

  defp screenshots(sandbox_id) do
    Repo.all(
      from sc in ScreenshotRecord,
        join: m in MediaRecord,
        on: m.id == sc.media_id,
        where: sc.sandbox_id == ^sandbox_id,
        order_by: [asc: sc.position, asc: sc.id],
        select: %{
          id: sc.id,
          caption: sc.caption,
          file: coalesce(m.display_file, m.original_file)
        }
    )
  end

  defp history(sandbox_id) do
    Repo.all(
      from h in EditHistoryRecord,
        left_join: u in UserRecord,
        on: u.id == h.user_id,
        where: h.sandbox_id == ^sandbox_id,
        order_by: [desc: h.inserted_at, desc: h.id],
        limit: ^@history_limit,
        select: %{id: h.id, fields: h.fields, at: h.inserted_at, username: u.username}
    )
  end

  defp counts(sandbox_id) do
    %{
      reviews: tally("reviews", sandbox_id),
      comments: tally("sandbox_comments", sandbox_id),
      updates: tally("sandbox_updates", sandbox_id),
      jobs: tally("sandbox_jobs", sandbox_id),
      suggestions: tally("sandbox_suggestions", sandbox_id),
      technologies: tally("sandbox_technologies", sandbox_id),
      screenshots: tally("sandbox_screenshots", sandbox_id)
    }
  end

  defp tally(table, sandbox_id) do
    Repo.aggregate(from(row in table, where: row.sandbox_id == ^sandbox_id), :count)
  end

  defp sandbox_exists(id) do
    if Repo.exists?(from s in SandboxRecord, where: s.id == ^id),
      do: :ok,
      else: {:error, :not_found}
  end

  defp user_by_username(username) do
    query =
      from u in UserRecord,
        where: u.username == ^username,
        select: %{id: u.id, username: u.username}

    case Repo.one(query) do
      nil -> {:error, :unknown_user}
      user -> {:ok, user}
    end
  end

  defp assigned_at(sandbox_id, user_id, now) do
    case Repo.get(OwnerRecord, sandbox_id) do
      %OwnerRecord{user_id: ^user_id, active: true, assigned_at: assigned_at} -> assigned_at
      _other -> now
    end
  end

  defp missing_owner(id) do
    case sandbox_exists(id) do
      :ok -> {:error, :no_owner}
      error -> error
    end
  end

  defp to_status({:ok, _value}), do: :ok
  defp to_status(error), do: error
end
