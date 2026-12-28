defmodule OpenSbc.Community.Infrastructure.EctoJobApplicationRepository do
  @moduledoc false

  @behaviour OpenSbc.Community.Application.JobApplicationRepository

  import Ecto.Query

  alias OpenSbc.Community.Infrastructure.JobApplicationRecord
  alias OpenSbc.Repo

  @impl true
  def submit(attributes) do
    changeset = JobApplicationRecord.changeset(%JobApplicationRecord{}, attributes)

    case Repo.insert(changeset) do
      {:ok, application} ->
        {:ok, application.id}

      {:error, changeset} ->
        if Keyword.has_key?(changeset.errors, :candidate_email),
          do: {:error, :duplicate},
          else: {:error, :storage}
    end
  end

  @impl true
  def list_for_job(job_id) do
    Repo.all(
      from(a in JobApplicationRecord,
        where: a.job_id == ^job_id,
        order_by: [desc: a.inserted_at, desc: a.id],
        select:
          map(a, [
            :id,
            :candidate_name,
            :candidate_email,
            :resume_url,
            :portfolio_url,
            :cover_letter,
            :status,
            :internal_notes,
            :inserted_at,
            :updated_at
          ])
      )
    )
  end

  @impl true
  def update_review(job_id, application_id, fields) do
    changes =
      fields
      |> Map.take([:status, :internal_notes])
      |> Map.put(:updated_at, DateTime.utc_now() |> DateTime.truncate(:second))
      |> Enum.to_list()

    case Repo.update_all(
           from(a in JobApplicationRecord,
             where: a.job_id == ^job_id and a.id == ^application_id
           ),
           set: changes
         ) do
      {1, _rows} -> :ok
      {_count, _rows} -> {:error, :not_found}
    end
  end
end
