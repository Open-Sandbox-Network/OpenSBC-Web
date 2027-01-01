defmodule OpenSbc.Community.Infrastructure.EctoJobApplicationRepository do
  @moduledoc false

  @behaviour OpenSbc.Community.Application.JobApplicationRepository

  import Ecto.Query

  alias OpenSbc.Community.Infrastructure.{
    JobRecord,
    JobApplicationRecord,
    PendingJobApplicationRecord
  }

  alias OpenSbc.Directory.Infrastructure.SandboxRecord
  alias OpenSbc.FeatureFlags.Application.FeatureFlags
  alias OpenSbc.Repo

  @impl true
  def stage(attributes, token_digest, expires_at) do
    pending_attributes =
      attributes
      |> Map.put(:token_digest, token_digest)
      |> Map.put(:expires_at, expires_at)

    changeset =
      PendingJobApplicationRecord.changeset(
        %PendingJobApplicationRecord{},
        pending_attributes
      )

    case Repo.insert(changeset) do
      {:ok, _pending} -> :ok
      {:error, _changeset} -> {:error, :storage}
    end
  end

  @impl true
  def confirm(token_digest, now) do
    Repo.transact(
      fn ->
        case Repo.one(
               from(p in PendingJobApplicationRecord,
                 where: p.token_digest == ^token_digest and p.expires_at > ^now
               )
             ) do
          nil ->
            {:error, :invalid}

          pending ->
            if accepting_applications?(pending.job_id) do
              attributes =
                pending
                |> Map.take([
                  :job_id,
                  :candidate_name,
                  :candidate_email,
                  :resume_url,
                  :portfolio_url,
                  :cover_letter,
                  :status
                ])

              case Repo.insert(
                     JobApplicationRecord.changeset(%JobApplicationRecord{}, attributes)
                   ) do
                {:ok, _application} ->
                  Repo.delete!(pending)
                  {:ok, pending.job_id}

                {:error, changeset} ->
                  Repo.delete!(pending)

                  if Keyword.has_key?(changeset.errors, :candidate_email),
                    do: {:ok, pending.job_id},
                    else: {:error, :storage}
              end
            else
              Repo.delete!(pending)
              {:error, :invalid}
            end
        end
      end,
      mode: :immediate
    )
  end

  @impl true
  def delete_pending(token_digest) do
    Repo.delete_all(
      from(p in PendingJobApplicationRecord, where: p.token_digest == ^token_digest)
    )

    :ok
  end

  @impl true
  def prune_pending(cutoff) do
    {deleted, _rows} =
      Repo.delete_all(from(p in PendingJobApplicationRecord, where: p.expires_at < ^cutoff))

    deleted
  end

  defp accepting_applications?(job_id) do
    state = FeatureFlags.state("ats_applications")
    today = Date.utc_today()

    query =
      from(j in JobRecord,
        join: s in SandboxRecord,
        on: s.id == j.sandbox_id,
        where:
          j.id == ^job_id and j.status == "open" and
            (is_nil(j.deadline) or j.deadline >= ^today) and
            s.published and is_nil(s.shut_down_on)
      )

    cond do
      state == :required -> Repo.exists?(query)
      state in [:trial, :on] -> Repo.exists?(where(query, [j, _s], j.ats_enabled))
      true -> false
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
