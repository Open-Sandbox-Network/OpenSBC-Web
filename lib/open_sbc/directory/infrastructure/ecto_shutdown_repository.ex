defmodule OpenSbc.Directory.Infrastructure.EctoShutdownRepository do
  @moduledoc false

  @behaviour OpenSbc.Directory.Application.Listings.ShutdownRepository

  import Ecto.Query

  alias OpenSbc.Directory.Infrastructure.SandboxRecord
  alias OpenSbc.Repo

  @impl true
  def mark_shut_down(sandbox_id, on, record_id) do
    from(s in SandboxRecord, where: s.id == ^sandbox_id)
    |> Repo.update_all(set: [shut_down_on: on, shutdown_record_id: record_id])

    :ok
  end

  @impl true
  def mark_reopened(sandbox_id) do
    from(s in SandboxRecord, where: s.id == ^sandbox_id)
    |> Repo.update_all(set: [shut_down_on: nil, shutdown_record_id: nil])

    :ok
  end
end
