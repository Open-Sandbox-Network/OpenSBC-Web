defmodule OpenSbc.Directory.Infrastructure.EctoContentLocator do
  @moduledoc false

  @behaviour OpenSbc.Directory.Application.ContentLocator

  import Ecto.Query

  alias OpenSbc.Community.Infrastructure.{JobRecord, UpdateRecord}
  alias OpenSbc.Repo

  @impl true
  def sandbox_of_update(update_id) do
    from(u in UpdateRecord,
      where: u.id == ^update_id and u.status == "published",
      select: u.sandbox_id
    )
    |> Repo.one()
    |> found()
  end

  @impl true
  def sandbox_of_job(job_id) do
    from(j in JobRecord, where: j.id == ^job_id, select: j.sandbox_id)
    |> Repo.one()
    |> found()
  end

  defp found(nil), do: {:error, :not_found}
  defp found(sandbox_id), do: {:ok, sandbox_id}
end
