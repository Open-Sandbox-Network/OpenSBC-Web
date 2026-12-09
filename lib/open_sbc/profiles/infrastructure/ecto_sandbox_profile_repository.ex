defmodule OpenSbc.Profiles.Infrastructure.EctoSandboxProfileRepository do
  @moduledoc false

  @behaviour OpenSbc.Profiles.Application.SandboxProfileRepository

  import Ecto.Query

  alias OpenSbc.Directory.Infrastructure.SandboxRecord
  alias OpenSbc.Media.Infrastructure.MediaRecord
  alias OpenSbc.Profiles.Domain.SandboxProfile
  alias OpenSbc.Profiles.Infrastructure.SandboxProfileRecord
  alias OpenSbc.Repo

  @sandbox_limit 1000

  @impl true
  def listed_entries(user_id) do
    from(p in SandboxProfileRecord,
      join: s in SandboxRecord,
      on: s.id == p.sandbox_id,
      left_join: icon in MediaRecord,
      on: icon.id == s.icon_media_id,
      where: p.user_id == ^user_id,
      order_by: [desc: p.favourite, asc: fragment("? COLLATE NOCASE", s.name), asc: s.id],
      limit: @sandbox_limit,
      select: {
        %{
          id: s.id,
          slug: s.slug,
          name: s.name,
          icon_file: coalesce(icon.display_file, icon.original_file),
          published: s.published
        },
        p.favourite,
        p.sandbox_username,
        p.profile_url
      }
    )
    |> Repo.all()
    |> Enum.map(fn {sandbox, favourite, username, profile_url} ->
      %{
        sandbox: sandbox,
        entry: %SandboxProfile{
          sandbox_id: sandbox.id,
          favourite: favourite,
          sandbox_username: username,
          profile_url: profile_url
        }
      }
    end)
  end

  @impl true
  def addable_sandboxes(user_id) do
    Repo.all(
      from s in SandboxRecord,
        left_join: p in SandboxProfileRecord,
        on: p.sandbox_id == s.id and p.user_id == ^user_id,
        where: s.published and is_nil(p.sandbox_id),
        order_by: [asc: fragment("? COLLATE NOCASE", s.name), asc: s.id],
        limit: @sandbox_limit,
        select: %{id: s.id, name: s.name}
    )
  end

  @impl true
  def published_sandbox(sandbox_id) do
    query =
      from s in SandboxRecord,
        where: s.id == ^sandbox_id and s.published,
        select: %{id: s.id, name: s.name}

    case Repo.one(query) do
      nil -> {:error, :not_found}
      sandbox -> {:ok, sandbox}
    end
  end

  @impl true
  def entry_exists?(user_id, sandbox_id) do
    Repo.exists?(
      from p in SandboxProfileRecord, where: p.user_id == ^user_id and p.sandbox_id == ^sandbox_id
    )
  end

  @impl true
  def apply_changes(_user_id, []), do: :ok

  def apply_changes(user_id, changes) do
    {:ok, :saved} =
      Repo.transact(fn ->
        Enum.each(changes, &apply_change(user_id, &1))
        {:ok, :saved}
      end)

    :ok
  end

  defp apply_change(user_id, {:delete, sandbox_id}) do
    Repo.delete_all(
      from p in SandboxProfileRecord, where: p.user_id == ^user_id and p.sandbox_id == ^sandbox_id
    )
  end

  defp apply_change(user_id, {:put, %SandboxProfile{} = entry}) do
    Repo.insert!(
      %SandboxProfileRecord{
        user_id: user_id,
        sandbox_id: entry.sandbox_id,
        favourite: entry.favourite,
        sandbox_username: entry.sandbox_username,
        profile_url: entry.profile_url
      },
      on_conflict: {:replace, [:favourite, :sandbox_username, :profile_url, :updated_at]},
      conflict_target: [:user_id, :sandbox_id]
    )
  end
end
