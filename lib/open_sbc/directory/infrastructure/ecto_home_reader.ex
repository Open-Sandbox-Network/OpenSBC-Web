defmodule OpenSbc.Directory.Infrastructure.EctoHomeReader do
  @moduledoc false

  @behaviour OpenSbc.Directory.Application.HomeReader

  import Ecto.Query

  alias OpenSbc.Community.Infrastructure.UpdateRecord
  alias OpenSbc.Directory.Infrastructure.{DirectoryEntryQuery, SandboxRecord, ScreenshotRecord}
  alias OpenSbc.Media.Infrastructure.MediaRecord
  alias OpenSbc.Repo
  alias OpenSbc.Reviews.Infrastructure.ReviewRecord

  @impl true
  def icon_mosaic(row_limit) do
    DirectoryEntryQuery.published()
    |> DirectoryEntryQuery.operating()
    |> where([icon: icon], not is_nil(icon.id))
    |> order_by([sandbox: s], desc: fragment("? = 'featured'", s.notice))
    |> DirectoryEntryQuery.order_by_reviews()
    |> DirectoryEntryQuery.entries(row_limit)
  end

  @impl true
  def totals do
    sandboxes = Repo.one(from s in SandboxRecord, where: s.published, select: count(s.id))

    reviews =
      Repo.one(
        from r in ReviewRecord,
          join: s in SandboxRecord,
          on: s.id == r.sandbox_id,
          where: s.published and not is_nil(r.body),
          select: count(r.id)
      )

    %{sandboxes: sandboxes, reviews: reviews}
  end

  @impl true
  def featured(row_limit) do
    DirectoryEntryQuery.published()
    |> DirectoryEntryQuery.operating()
    |> where([sandbox: s], s.notice == "featured")
    |> DirectoryEntryQuery.order_by_reviews()
    |> DirectoryEntryQuery.entries(row_limit)
  end

  @impl true
  def featured_imagery(row_limit) do
    featured =
      from(s in SandboxRecord,
        where: s.published and s.notice == "featured" and is_nil(s.shut_down_on),
        select: s.id
      )

    banners =
      from(s in SandboxRecord,
        join: m in MediaRecord,
        on: m.id == s.banner_media_id,
        where: s.id in subquery(featured),
        order_by: [asc: s.id],
        select: coalesce(m.display_file, m.original_file)
      )
      |> Repo.all()

    screenshots =
      from(shot in ScreenshotRecord,
        join: m in MediaRecord,
        on: m.id == shot.media_id,
        where: shot.sandbox_id in subquery(featured),
        order_by: [asc: shot.position, asc: shot.sandbox_id, asc: shot.id],
        select: coalesce(m.display_file, m.original_file)
      )
      |> Repo.all()

    (banners ++ screenshots)
    |> Enum.uniq()
    |> Enum.take(row_limit)
  end

  @impl true
  def highest_rated(minimum_ratings, row_limit) do
    DirectoryEntryQuery.published()
    |> DirectoryEntryQuery.operating()
    |> where([stats: stats], coalesce(stats.rating_count, 0) >= ^minimum_ratings)
    |> DirectoryEntryQuery.order_by_rating()
    |> DirectoryEntryQuery.entries(row_limit)
  end

  @impl true
  def latest_updates(row_limit) do
    from(u in UpdateRecord,
      join: s in SandboxRecord,
      on: s.id == u.sandbox_id,
      left_join: icon in MediaRecord,
      on: icon.id == s.icon_media_id,
      where: u.status == "published" and s.published,
      order_by: [desc: coalesce(u.published_at, u.inserted_at), desc: u.id],
      limit: ^row_limit,
      select: %{
        id: u.id,
        title: u.title,
        published_at: u.published_at,
        inserted_at: u.inserted_at,
        sandbox_slug: s.slug,
        sandbox_name: s.name,
        sandbox_icon_file: coalesce(icon.display_file, icon.original_file)
      }
    )
    |> Repo.all()
    |> Enum.map(fn row ->
      %{
        id: row.id,
        title: row.title,
        at: row.published_at || row.inserted_at,
        sandbox_slug: row.sandbox_slug,
        sandbox_name: row.sandbox_name,
        sandbox_icon_file: row.sandbox_icon_file
      }
    end)
  end
end
