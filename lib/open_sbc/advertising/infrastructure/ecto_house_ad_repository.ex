defmodule OpenSbc.Advertising.Infrastructure.EctoHouseAdRepository do
  @moduledoc false

  @behaviour OpenSbc.Advertising.Application.HouseAdRepository

  import Ecto.Query

  alias OpenSbc.Advertising.Infrastructure.HouseAdRecord
  alias OpenSbc.Repo

  @impl true
  def featured(surface, limit) do
    from(ad in HouseAdRecord,
      where: ad.surface == ^surface and ad.active,
      order_by: [asc: ad.position, asc: ad.id],
      limit: ^limit,
      select: %{title: ad.title, path: ad.path}
    )
    |> Repo.all()
  end

  @impl true
  def list do
    Repo.all(from(ad in HouseAdRecord, order_by: [asc: ad.surface, asc: ad.position, asc: ad.id]))
  end

  @impl true
  def create(attrs) do
    case Repo.insert(Ecto.Changeset.change(%HouseAdRecord{}, attrs)) do
      {:ok, _ad} -> :ok
      {:error, changeset} -> {:error, changeset}
    end
  end

  @impl true
  def update(id, attrs) do
    case Repo.get(HouseAdRecord, id) do
      nil ->
        {:error, :not_found}

      ad ->
        case Repo.update(Ecto.Changeset.change(ad, attrs)) do
          {:ok, _ad} -> :ok
          {:error, changeset} -> {:error, changeset}
        end
    end
  end
end
