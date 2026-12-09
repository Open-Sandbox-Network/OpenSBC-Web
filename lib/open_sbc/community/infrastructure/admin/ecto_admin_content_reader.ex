defmodule OpenSbc.Community.Infrastructure.Admin.EctoAdminContentReader do
  @moduledoc false

  @behaviour OpenSbc.Community.Application.Admin.AdminContentReader

  import Ecto.Query

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Community.Infrastructure.{JobRecord, UpdateRecord}
  alias OpenSbc.Directory.Infrastructure.{OwnerActivityRecord, SandboxRecord}
  alias OpenSbc.Repo

  @impl true
  def updates(offset, limit) do
    Repo.all(
      from u in UpdateRecord,
        join: s in SandboxRecord,
        on: s.id == u.sandbox_id,
        join: a in UserRecord,
        on: a.id == u.author_id,
        order_by: [desc: coalesce(u.published_at, u.inserted_at), desc: u.id],
        offset: ^offset,
        limit: ^limit,
        select: %{
          id: u.id,
          title: u.title,
          status: u.status,
          published_at: u.published_at,
          inserted_at: u.inserted_at,
          author: a.username,
          sandbox: %{id: s.id, slug: s.slug, name: s.name}
        }
    )
  end

  @impl true
  def jobs(offset, limit) do
    Repo.all(
      from j in JobRecord,
        join: s in SandboxRecord,
        on: s.id == j.sandbox_id,
        join: a in UserRecord,
        on: a.id == j.author_id,
        order_by: [desc: j.inserted_at, desc: j.id],
        offset: ^offset,
        limit: ^limit,
        select: %{
          id: j.id,
          title: j.title,
          status: j.status,
          inserted_at: j.inserted_at,
          author: a.username,
          sandbox: %{id: s.id, slug: s.slug, name: s.name}
        }
    )
  end

  @impl true
  def activity(offset, limit) do
    Repo.all(
      from a in OwnerActivityRecord,
        left_join: u in UserRecord,
        on: u.id == a.user_id,
        left_join: s in SandboxRecord,
        on: s.id == a.sandbox_id,
        order_by: [desc: a.inserted_at, desc: a.id],
        offset: ^offset,
        limit: ^limit,
        select: %{
          id: a.id,
          action: a.action,
          target_type: a.target_type,
          target_id: a.target_id,
          details: a.details,
          at: a.inserted_at,
          username: u.username,
          user_id: u.id,
          sandbox_name: s.name,
          sandbox_slug: s.slug
        }
    )
  end
end
