defmodule OpenSbc.Directory.Infrastructure.EctoOwnerActivityLog do
  @moduledoc false

  @behaviour OpenSbc.Directory.Application.OwnerActivityLog

  import Ecto.Query

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Directory.Infrastructure.OwnerActivityRecord
  alias OpenSbc.Repo

  @impl true
  def append(entry) do
    OwnerActivityRecord
    |> struct(entry)
    |> Repo.insert!()

    :ok
  end

  @impl true
  def recent(sandbox_id, limit) do
    Repo.all(
      from a in OwnerActivityRecord,
        join: u in UserRecord,
        on: u.id == a.user_id,
        where: a.sandbox_id == ^sandbox_id,
        order_by: [desc: a.inserted_at, desc: a.id],
        limit: ^limit,
        select: %{
          action: a.action,
          target_type: a.target_type,
          target_id: a.target_id,
          details: a.details,
          at: a.inserted_at,
          username: u.username
        }
    )
  end
end
