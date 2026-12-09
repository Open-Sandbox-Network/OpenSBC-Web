defmodule OpenSbc.Site.Infrastructure.Admin.EctoAdminBannerRepository do
  @moduledoc false

  @behaviour OpenSbc.Site.Application.Admin.AdminBannerRepository

  import Ecto.Query

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Repo
  alias OpenSbc.Site.Infrastructure.BannerRecord

  @impl true
  def recent(limit) do
    Repo.all(
      from b in rows(),
        order_by: [desc: b.active, desc: b.updated_at, desc: b.id],
        limit: ^limit
    )
  end

  @impl true
  def fetch(id) do
    case Repo.one(from b in rows(), where: b.id == ^id) do
      nil -> {:error, :not_found}
      row -> {:ok, row}
    end
  end

  @impl true
  def create(attrs, actor_id, activate) do
    Repo.transact(
      fn ->
        if activate, do: deactivate_all(DateTime.utc_now(:second))

        banner =
          Repo.insert!(%BannerRecord{
            message: attrs.message,
            level: attrs.level,
            link_url: attrs.link_url,
            link_label: attrs.link_label,
            active: activate,
            created_by_id: actor_id
          })

        {:ok, banner.id}
      end,
      mode: :immediate
    )
  end

  @impl true
  def update(id, attrs) do
    case Repo.get(BannerRecord, id) do
      nil ->
        {:error, :not_found}

      banner ->
        banner
        |> Ecto.Changeset.change(Map.take(attrs, [:message, :level, :link_url, :link_label]))
        |> Repo.update!()

        :ok
    end
  end

  @impl true
  def activate(id) do
    now = DateTime.utc_now(:second)

    result =
      Repo.transact(
        fn ->
          if Repo.exists?(from b in BannerRecord, where: b.id == ^id) do
            deactivate_all(now)

            Repo.update_all(from(b in BannerRecord, where: b.id == ^id),
              set: [active: true, updated_at: now]
            )

            {:ok, id}
          else
            {:error, :not_found}
          end
        end,
        mode: :immediate
      )

    case result do
      {:ok, _id} -> :ok
      error -> error
    end
  end

  @impl true
  def deactivate(id) do
    query = from b in BannerRecord, where: b.id == ^id

    case Repo.update_all(query, set: [active: false, updated_at: DateTime.utc_now(:second)]) do
      {0, _rows} -> {:error, :not_found}
      {_count, _rows} -> :ok
    end
  end

  @impl true
  def delete(id) do
    case Repo.delete_all(from b in BannerRecord, where: b.id == ^id) do
      {0, _rows} -> {:error, :not_found}
      {_count, _rows} -> :ok
    end
  end

  defp rows do
    from b in BannerRecord,
      left_join: u in UserRecord,
      on: u.id == b.created_by_id,
      select: %{
        id: b.id,
        message: b.message,
        level: b.level,
        link_url: b.link_url,
        link_label: b.link_label,
        active: b.active,
        updated_at: b.updated_at,
        created_by: u.username
      }
  end

  defp deactivate_all(now) do
    Repo.update_all(from(b in BannerRecord, where: b.active),
      set: [active: false, updated_at: now]
    )
  end
end
