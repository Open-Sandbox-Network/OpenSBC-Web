defmodule OpenSbc.Directory.Infrastructure.Listings.EctoListingRepository do
  @moduledoc false

  @behaviour OpenSbc.Directory.Application.Listings.ListingRepository

  import Ecto.Query

  alias OpenSbc.Directory.Domain.Listings.{ChangeCodes, ListingSlug, OwnedListing, Screenshot}

  alias OpenSbc.Directory.Infrastructure.{
    EditHistoryRecord,
    OwnerRecord,
    SandboxRecord,
    ScreenshotRecord
  }

  alias OpenSbc.Media.Infrastructure.MediaRecord
  alias OpenSbc.Repo

  @impl true
  def owned_listings(user_id) do
    Repo.all(
      from s in SandboxRecord,
        join: o in OwnerRecord,
        on: o.sandbox_id == s.id,
        left_join: icon in MediaRecord,
        on: icon.id == s.icon_media_id,
        where: o.user_id == ^user_id and o.active,
        order_by: [asc: s.name, asc: s.id],
        select: %{
          id: s.id,
          slug: s.slug,
          name: s.name,
          icon_file: coalesce(icon.display_file, icon.original_file),
          published: s.published,
          locked: s.locked,
          publishing_suspended: o.publishing_suspended
        }
    )
    |> Enum.map(&struct!(OwnedListing, &1))
  end

  @impl true
  def owned_count(user_id) do
    Repo.aggregate(from(o in OwnerRecord, where: o.user_id == ^user_id and o.active), :count)
  end

  @impl true
  def create_facts(user_id, name) do
    %{owned_count: owned_count(user_id), name_taken: name_exists?(name, nil)}
  end

  @impl true
  def create(attributes, creator_id, decide) do
    Repo.transact(
      fn ->
        case decide.(create_facts(creator_id, attributes.name)) do
          nil -> insert_listing(attributes, creator_id)
          block -> {:error, block}
        end
      end,
      mode: :immediate
    )
  end

  @impl true
  def name_taken?(name, except_sandbox_id), do: name_exists?(name, except_sandbox_id)

  @impl true
  def update(sandbox_id, changes, codes, actor_id) do
    Repo.transact(
      fn ->
        if Map.has_key?(changes, :name) and name_exists?(changes.name, sandbox_id) do
          {:error, :name_taken}
        else
          Repo.update_all(
            from(s in SandboxRecord, where: s.id == ^sandbox_id),
            set: Map.to_list(changes) ++ [updated_at: now()]
          )

          insert_history(sandbox_id, actor_id, codes)
          {:ok, :updated}
        end
      end,
      mode: :immediate
    )
    |> case do
      {:ok, :updated} -> :ok
      {:error, :name_taken} -> {:error, :name_taken}
    end
  end

  @impl true
  def screenshots(sandbox_id) do
    Repo.all(
      from sc in ScreenshotRecord,
        join: m in MediaRecord,
        on: m.id == sc.media_id,
        where: sc.sandbox_id == ^sandbox_id,
        order_by: [asc: sc.position, asc: sc.id],
        select: %{
          id: sc.id,
          caption: sc.caption,
          position: sc.position,
          file: coalesce(m.display_file, m.original_file)
        }
    )
    |> Enum.map(&struct!(Screenshot, &1))
  end

  @impl true
  def screenshot_count(sandbox_id) do
    Repo.aggregate(from(sc in ScreenshotRecord, where: sc.sandbox_id == ^sandbox_id), :count)
  end

  @impl true
  def add_screenshot(sandbox_id, media_id, caption, actor_id, max_per_listing) do
    Repo.transact(
      fn ->
        if screenshot_count(sandbox_id) >= max_per_listing do
          {:error, :too_many}
        else
          Repo.insert!(%ScreenshotRecord{
            sandbox_id: sandbox_id,
            media_id: media_id,
            caption: caption,
            position: next_position(sandbox_id),
            created_by_id: actor_id
          })

          insert_history(sandbox_id, actor_id, [ChangeCodes.screenshot_added()])
          {:ok, :added}
        end
      end,
      mode: :immediate
    )
    |> case do
      {:ok, :added} -> :ok
      {:error, :too_many} -> {:error, :too_many}
    end
  end

  @impl true
  def remove_screenshot(sandbox_id, screenshot_id, actor_id) do
    Repo.transact(fn ->
      query =
        from sc in ScreenshotRecord,
          where: sc.id == ^screenshot_id and sc.sandbox_id == ^sandbox_id

      case Repo.delete_all(query) do
        {0, _rows} ->
          {:error, :not_found}

        {_count, _rows} ->
          insert_history(sandbox_id, actor_id, [ChangeCodes.screenshot_removed()])
          {:ok, :removed}
      end
    end)
    |> case do
      {:ok, :removed} -> :ok
      {:error, :not_found} -> {:error, :not_found}
    end
  end

  defp insert_listing(attributes, creator_id) do
    slug = ListingSlug.generate(attributes.name, &slug_exists?/1)

    sandbox =
      SandboxRecord
      |> struct(attributes)
      |> Map.merge(%{slug: slug, notice: "none", published: true, locked: false})
      |> Repo.insert!()

    Repo.insert!(%OwnerRecord{
      sandbox_id: sandbox.id,
      user_id: creator_id,
      assigned_by_id: creator_id,
      assigned_at: now(),
      active: true,
      publishing_suspended: false
    })

    insert_history(sandbox.id, creator_id, [ChangeCodes.created()])
    {:ok, %{id: sandbox.id, slug: slug}}
  end

  defp insert_history(sandbox_id, actor_id, codes) do
    Repo.insert!(%EditHistoryRecord{
      sandbox_id: sandbox_id,
      user_id: actor_id,
      fields: ChangeCodes.history_entry(codes)
    })
  end

  defp name_exists?(name, nil), do: Repo.exists?(from s in SandboxRecord, where: s.name == ^name)

  defp name_exists?(name, except_sandbox_id) do
    Repo.exists?(from s in SandboxRecord, where: s.name == ^name and s.id != ^except_sandbox_id)
  end

  defp slug_exists?(slug), do: Repo.exists?(from s in SandboxRecord, where: s.slug == ^slug)

  defp next_position(sandbox_id) do
    query =
      from sc in ScreenshotRecord, where: sc.sandbox_id == ^sandbox_id, select: max(sc.position)

    (Repo.one(query) || 0) + 1
  end

  defp now, do: DateTime.utc_now() |> DateTime.truncate(:second)
end
