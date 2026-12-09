defmodule OpenSbc.Reviews.Infrastructure.Admin.EctoAdminReviewRepository do
  @moduledoc false

  @behaviour OpenSbc.Reviews.Application.Admin.AdminReviewRepository

  import Ecto.Query

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Directory.Infrastructure.SandboxRecord
  alias OpenSbc.Repo
  alias OpenSbc.Reviews.Infrastructure.ReviewRecord

  @impl true
  def written(offset, limit) do
    Repo.all(
      from r in ReviewRecord,
        join: s in SandboxRecord,
        on: s.id == r.sandbox_id,
        join: u in UserRecord,
        on: u.id == r.user_id,
        where: not is_nil(r.body),
        order_by: [desc: r.written_at, desc: r.id],
        offset: ^offset,
        limit: ^limit,
        select: %{
          id: r.id,
          title: r.title,
          rating: r.rating,
          featured: r.featured,
          written_at: r.written_at,
          author: u.username,
          sandbox: %{id: s.id, slug: s.slug, name: s.name}
        }
    )
  end

  @impl true
  def set_featured(id, featured) do
    case Repo.update_all(from(r in ReviewRecord, where: r.id == ^id), set: [featured: featured]) do
      {0, _rows} -> {:error, :not_found}
      {_count, _rows} -> :ok
    end
  end

  @impl true
  def remove(id) do
    case Repo.delete_all(from(r in ReviewRecord, where: r.id == ^id)) do
      {0, _rows} -> {:error, :not_found}
      {_count, _rows} -> :ok
    end
  end
end
