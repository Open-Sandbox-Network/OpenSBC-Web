defmodule OpenSbc.Community.Infrastructure.EctoUpdateRepository do
  @moduledoc false

  @behaviour OpenSbc.Community.Application.UpdateRepository

  import Ecto.Query

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Community.Infrastructure.UpdateRecord
  alias OpenSbc.Directory.Infrastructure.SandboxRecord
  alias OpenSbc.Media.Infrastructure.MediaRecord
  alias OpenSbc.Repo

  @impl true
  def list_for_sandbox(sandbox_id, include_drafts, row_offset, row_limit) do
    summary_query()
    |> where([update: u], u.sandbox_id == ^sandbox_id)
    |> only_published(include_drafts)
    |> order_by([update: u], desc: coalesce(u.published_at, u.inserted_at), desc: u.id)
    |> offset(^row_offset)
    |> limit(^row_limit)
    |> Repo.all()
  end

  @impl true
  def fetch(id) do
    summary_query()
    |> where([update: u], u.id == ^id)
    |> fetch_one()
  end

  @impl true
  def fetch_in_sandbox(id, sandbox_id) do
    summary_query()
    |> where([update: u], u.id == ^id and u.sandbox_id == ^sandbox_id)
    |> fetch_one()
  end

  @impl true
  def latest_created_at(sandbox_id, author_id) do
    Repo.one(
      from u in UpdateRecord,
        where: u.sandbox_id == ^sandbox_id and u.author_id == ^author_id,
        order_by: [desc: u.inserted_at, desc: u.id],
        limit: 1,
        select: u.inserted_at
    )
  end

  @impl true
  def insert(attributes) do
    record = Repo.insert!(struct(UpdateRecord, attributes))
    {:ok, record.id}
  end

  @impl true
  def update(id, attributes) do
    changes =
      attributes
      |> Map.take([:title, :content, :status, :cover_media_id, :published_at])
      |> Map.put(:updated_at, DateTime.utc_now() |> DateTime.truncate(:second))
      |> Enum.to_list()

    case Repo.update_all(from(u in UpdateRecord, where: u.id == ^id), set: changes) do
      {1, _rows} -> :ok
      {_count, _rows} -> {:error, :not_found}
    end
  end

  @impl true
  def delete(id) do
    Repo.delete_all(from u in UpdateRecord, where: u.id == ^id)
    :ok
  end

  @impl true
  def feed(row_limit) do
    Repo.all(
      from u in UpdateRecord,
        join: s in SandboxRecord,
        on: s.id == u.sandbox_id,
        join: a in UserRecord,
        on: a.id == u.author_id,
        where: u.status == "published" and s.published == true,
        order_by: [desc: coalesce(u.published_at, u.inserted_at), desc: u.id],
        limit: ^row_limit,
        select: %{
          id: u.id,
          title: u.title,
          content: u.content,
          published_at: u.published_at,
          inserted_at: u.inserted_at,
          sandbox_name: s.name,
          sandbox_slug: s.slug,
          author_username: a.username,
          author_display_name: a.display_name
        }
    )
  end

  defp summary_query do
    from u in UpdateRecord,
      as: :update,
      join: a in UserRecord,
      as: :author,
      on: a.id == u.author_id,
      left_join: m in MediaRecord,
      as: :cover,
      on: m.id == u.cover_media_id,
      select: %{
        id: u.id,
        sandbox_id: u.sandbox_id,
        author_id: u.author_id,
        title: u.title,
        content: u.content,
        status: u.status,
        cover_media_id: u.cover_media_id,
        cover_file: coalesce(m.display_file, m.original_file),
        cover_original_file: m.original_file,
        published_at: u.published_at,
        inserted_at: u.inserted_at,
        updated_at: u.updated_at,
        author_username: a.username,
        author_name: fragment("coalesce(nullif(?, ''), ?)", a.display_name, a.username),
        comment_count:
          fragment("(SELECT count(*) FROM update_comments c WHERE c.update_id = ?)", u.id)
      }
  end

  defp only_published(query, true), do: query
  defp only_published(query, false), do: where(query, [update: u], u.status == "published")

  defp fetch_one(query) do
    case Repo.one(query) do
      nil -> {:error, :not_found}
      update -> {:ok, update}
    end
  end
end
