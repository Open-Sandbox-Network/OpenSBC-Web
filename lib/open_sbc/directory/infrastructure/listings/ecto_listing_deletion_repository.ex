defmodule OpenSbc.Directory.Infrastructure.Listings.EctoListingDeletionRepository do
  @moduledoc false

  @behaviour OpenSbc.Directory.Application.Listings.ListingDeletionRepository

  import Ecto.Query

  alias OpenSbc.Directory.Infrastructure.SandboxRecord
  alias OpenSbc.Repo

  @impl true
  def transaction(function), do: Repo.transact(function, mode: :immediate)

  @impl true
  def delete(sandbox_id) do
    case Repo.delete_all(from s in SandboxRecord, where: s.id == ^sandbox_id) do
      {1, _rows} -> :ok
      {0, _rows} -> {:error, :not_found}
    end
  end
end
