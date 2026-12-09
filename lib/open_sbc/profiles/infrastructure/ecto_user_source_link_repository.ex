defmodule OpenSbc.Profiles.Infrastructure.EctoUserSourceLinkRepository do
  @moduledoc false

  @behaviour OpenSbc.Profiles.Application.UserSourceLinkRepository

  import Ecto.Query

  alias OpenSbc.Profiles.Infrastructure.UserSourceLinkRecord
  alias OpenSbc.Repo

  @list_limit 50

  @impl true
  def list(user_id) do
    from(l in UserSourceLinkRecord,
      where: l.user_id == ^user_id,
      order_by: [
        asc: fragment("? IS NOT NULL", l.repo),
        asc: l.host,
        asc: l.handle,
        asc: l.repo
      ],
      limit: @list_limit
    )
    |> Repo.all()
    |> Enum.map(&to_entry/1)
  end

  @impl true
  def count(user_id) do
    Repo.aggregate(from(l in UserSourceLinkRecord, where: l.user_id == ^user_id), :count)
  end

  @impl true
  def listed?(user_id, url) do
    Repo.exists?(from l in UserSourceLinkRecord, where: l.user_id == ^user_id and l.url == ^url)
  end

  @impl true
  def add(user_id, link, label) do
    record = %UserSourceLinkRecord{
      user_id: user_id,
      url: link.url,
      host: link.host,
      forge: link.forge,
      handle: link.handle,
      repo: link.repo,
      label: label
    }

    case Repo.insert(record, on_conflict: :nothing, conflict_target: [:user_id, :url]) do
      {:ok, %UserSourceLinkRecord{id: id} = saved} when is_integer(id) -> {:ok, to_entry(saved)}
      _ignored -> {:error, :duplicate}
    end
  end

  @impl true
  def remove(user_id, link_id) do
    case Repo.delete_all(
           from l in UserSourceLinkRecord, where: l.id == ^link_id and l.user_id == ^user_id
         ) do
      {0, _rows} -> {:error, :not_found}
      {_count, _rows} -> :ok
    end
  end

  defp to_entry(%UserSourceLinkRecord{} = record) do
    %{
      id: record.id,
      url: record.url,
      host: record.host,
      forge: record.forge,
      handle: record.handle,
      repo: record.repo,
      label: record.label
    }
  end
end
