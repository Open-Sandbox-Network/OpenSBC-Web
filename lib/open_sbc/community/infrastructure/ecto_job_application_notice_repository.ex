defmodule OpenSbc.Community.Infrastructure.EctoJobApplicationNoticeRepository do
  @moduledoc false

  @behaviour OpenSbc.Community.Application.JobApplicationNoticeRepository

  import Ecto.Query

  alias OpenSbc.Community.Infrastructure.SiteNoticeRecord
  alias OpenSbc.Repo

  @impl true
  def active?(notice_key, now) do
    Repo.exists?(
      from(n in SiteNoticeRecord,
        where:
          n.notice_key == ^notice_key and n.enabled and n.visible_from <= ^now and
            n.visible_until > ^now
      )
    )
  end

  @impl true
  def schedule(notice_key) do
    case Repo.one(
           from(n in SiteNoticeRecord,
             where: n.notice_key == ^notice_key,
             select: %{
               visible_from: n.visible_from,
               visible_until: n.visible_until,
               enabled: n.enabled
             }
           )
         ) do
      nil -> {:error, :not_found}
      schedule -> {:ok, schedule}
    end
  end

  @impl true
  def update(notice_key, attrs) do
    case Repo.get(SiteNoticeRecord, notice_key) do
      nil ->
        {:error, :not_found}

      notice ->
        notice
        |> Ecto.Changeset.change(attrs)
        |> Repo.update!()

        :ok
    end
  end
end
