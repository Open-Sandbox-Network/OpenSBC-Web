defmodule OpenSbc.Directory.Infrastructure.EctoOwnershipRepository do
  @moduledoc false

  @behaviour OpenSbc.Directory.Application.Listings.OwnershipRepository

  alias OpenSbc.Directory.Infrastructure.Admin.ListingWrites
  alias OpenSbc.Directory.Infrastructure.OwnerRecord
  alias OpenSbc.Repo

  @impl true
  def transfer(sandbox_id, from_user_id, to_user_id, now) do
    Repo.transact(
      fn ->
        case Repo.get(OwnerRecord, sandbox_id) do
          %OwnerRecord{active: true, user_id: ^from_user_id} ->
            :ok = ListingWrites.grant_owner(sandbox_id, to_user_id, from_user_id, now)
            :ok = ListingWrites.history(sandbox_id, "owner", from_user_id)
            {:ok, :transferred}

          _changed ->
            {:error, :owner_changed}
        end
      end,
      mode: :immediate
    )
    |> case do
      {:ok, :transferred} -> :ok
      {:error, :owner_changed} -> {:error, :owner_changed}
    end
  end
end
