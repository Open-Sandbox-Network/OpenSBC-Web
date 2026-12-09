defmodule OpenSbc.Profiles.Infrastructure.EctoDiscordLinkRepository do
  @moduledoc false

  @behaviour OpenSbc.Profiles.Application.DiscordLinkRepository

  import Ecto.Query

  alias Ecto.Changeset
  alias OpenSbc.Accounts.Infrastructure.DiscordLinkRecord
  alias OpenSbc.Profiles.Domain.DiscordIdentity
  alias OpenSbc.Repo

  @impl true
  def for_user(user_id) do
    Repo.one(
      from d in DiscordLinkRecord,
        where: d.user_id == ^user_id,
        select: %{
          discord_username: d.discord_username,
          discord_global_name: d.discord_global_name,
          linked_at: d.linked_at
        }
    )
  end

  @impl true
  def link(user_id, %DiscordIdentity{} = identity, linked_at) do
    result =
      Repo.transact(fn ->
        owner =
          Repo.one(
            from d in DiscordLinkRecord,
              where: d.discord_user_id == ^identity.id,
              select: d.user_id
          )

        if owner in [nil, user_id],
          do: upsert(user_id, identity, linked_at),
          else: {:error, :taken}
      end)

    case result do
      {:ok, _record} -> :ok
      {:error, _reason} -> {:error, :taken}
    end
  end

  @impl true
  def unlink(user_id) do
    Repo.delete_all(from d in DiscordLinkRecord, where: d.user_id == ^user_id)
    :ok
  end

  defp upsert(user_id, identity, linked_at) do
    %DiscordLinkRecord{user_id: user_id}
    |> Changeset.change(
      discord_user_id: identity.id,
      discord_username: identity.username,
      discord_global_name: identity.global_name,
      linked_at: linked_at
    )
    |> Changeset.unique_constraint(:discord_user_id)
    |> Repo.insert(
      on_conflict:
        {:replace, [:discord_user_id, :discord_username, :discord_global_name, :linked_at]},
      conflict_target: :user_id
    )
  end
end
