defmodule OpenSbc.Community.Infrastructure.Comments.EctoCommentRepository do
  @moduledoc false

  @behaviour OpenSbc.Community.Application.Comments.CommentRepository

  import Ecto.Query

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Community.Infrastructure.CommentRecord
  alias OpenSbc.Media.Infrastructure.MediaRecord
  alias OpenSbc.Repo

  @impl true
  def page(sandbox_id, offset, row_limit) do
    Repo.all(
      from c in CommentRecord,
        join: u in UserRecord,
        on: u.id == c.user_id,
        left_join: avatar in MediaRecord,
        on: avatar.id == u.avatar_media_id,
        where: c.sandbox_id == ^sandbox_id,
        order_by: [desc: c.inserted_at, desc: c.id],
        offset: ^offset,
        limit: ^row_limit,
        select: %{
          id: c.id,
          body: c.body,
          at: c.inserted_at,
          author_id: u.id,
          username: u.username,
          display_name: u.display_name,
          avatar_file: coalesce(avatar.display_file, avatar.original_file)
        }
    )
  end

  @impl true
  def count(sandbox_id) do
    Repo.one(from c in CommentRecord, where: c.sandbox_id == ^sandbox_id, select: count(c.id))
  end

  @impl true
  def insert(%{sandbox_id: sandbox_id, user_id: user_id, body: body}) do
    record = Repo.insert!(%CommentRecord{sandbox_id: sandbox_id, user_id: user_id, body: body})
    {:ok, record.id}
  end

  @impl true
  def get(id) do
    Repo.one(
      from c in CommentRecord,
        where: c.id == ^id,
        select: %{id: c.id, sandbox_id: c.sandbox_id, user_id: c.user_id, body: c.body}
    )
  end

  @impl true
  def delete(id) do
    Repo.delete_all(from c in CommentRecord, where: c.id == ^id)
    :ok
  end
end
