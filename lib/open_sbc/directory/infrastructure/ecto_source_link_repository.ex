defmodule OpenSbc.Directory.Infrastructure.EctoSourceLinkRepository do
  @moduledoc false

  @behaviour OpenSbc.Directory.Application.SourceLinkRepository

  import Ecto.Query

  alias OpenSbc.Directory.Infrastructure.SourceLinkRecord
  alias OpenSbc.Repo

  @impl true
  def list(sandbox_id) do
    Repo.all(
      from l in SourceLinkRecord,
        where: l.sandbox_id == ^sandbox_id,
        order_by: [
          asc: fragment("? IS NOT NULL", l.repo),
          asc: l.host,
          asc: l.handle,
          asc: l.repo,
          asc: l.id
        ],
        select: %{
          id: l.id,
          url: l.url,
          host: l.host,
          forge: l.forge,
          handle: l.handle,
          repo: l.repo,
          label: l.label
        }
    )
  end

  @impl true
  def count(sandbox_id) do
    Repo.one(from l in SourceLinkRecord, where: l.sandbox_id == ^sandbox_id, select: count(l.id))
  end

  @impl true
  def insert(%{sandbox_id: sandbox_id, url: url} = link) do
    duplicate =
      Repo.exists?(
        from l in SourceLinkRecord, where: l.sandbox_id == ^sandbox_id and l.url == ^url
      )

    if duplicate do
      {:error, :duplicate}
    else
      case Repo.insert!(struct(SourceLinkRecord, link), on_conflict: :nothing) do
        %SourceLinkRecord{id: nil} -> {:error, :duplicate}
        %SourceLinkRecord{id: id} -> {:ok, id}
      end
    end
  end

  @impl true
  def delete(sandbox_id, link_id) do
    case Repo.delete_all(
           from l in SourceLinkRecord, where: l.id == ^link_id and l.sandbox_id == ^sandbox_id
         ) do
      {0, _rows} -> {:error, :not_found}
      {_count, _rows} -> :ok
    end
  end
end
