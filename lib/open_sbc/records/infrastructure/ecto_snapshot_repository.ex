defmodule OpenSbc.Records.Infrastructure.EctoSnapshotRepository do
  @moduledoc false

  @behaviour OpenSbc.Records.Application.SnapshotRepository

  import Ecto.Query

  alias OpenSbc.Repo

  @impl true
  def save(entry_id, data) do
    Repo.insert_all("record_snapshots", [%{record_entry_id: entry_id, data: JSON.encode!(data)}])
    :ok
  end

  @impl true
  def get(entry_id) do
    from(s in "record_snapshots", where: s.record_entry_id == ^entry_id, select: s.data)
    |> Repo.one()
    |> then(&(&1 && JSON.decode!(&1)))
  end
end
