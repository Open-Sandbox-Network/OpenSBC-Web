defmodule OpenSbc.Community.Infrastructure.EctoUpdateCommentRepository do
  @moduledoc false

  @behaviour OpenSbc.Community.Application.UpdateCommentRepository

  import Ecto.Query

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Community.Infrastructure.UpdateCommentRecord
  alias OpenSbc.Media.Infrastructure.MediaRecord
  alias OpenSbc.Repo

  @impl true
  def latest(update_id, limit) do
    Repo.all(
      from c in UpdateCommentRecord,
        join: a in UserRecord,
        on: a.id == c.author_id,
        left_join: m in MediaRecord,
        on: m.id == a.avatar_media_id,
        where: c.update_id == ^update_id,
        order_by: [desc: c.inserted_at, desc: c.id],
        limit: ^limit,
        select: %{
          id: c.id,
          author_id: c.author_id,
          content: c.content,
          inserted_at: c.inserted_at,
          author_username: a.username,
          author_name: fragment("coalesce(nullif(?, ''), ?)", a.display_name, a.username),
          author_avatar_file: coalesce(m.display_file, m.original_file)
        }
    )
    |> Enum.reverse()
  end

  @impl true
  def fetch(id) do
    query =
      from c in UpdateCommentRecord,
        where: c.id == ^id,
        select: %{id: c.id, update_id: c.update_id, author_id: c.author_id}

    case Repo.one(query) do
      nil -> {:error, :not_found}
      comment -> {:ok, comment}
    end
  end

  @impl true
  def insert(attributes) do
    record = Repo.insert!(struct(UpdateCommentRecord, attributes))
    {:ok, record.id}
  end

  @impl true
  def delete(id) do
    Repo.delete_all(from c in UpdateCommentRecord, where: c.id == ^id)
    :ok
  end
end
