defmodule OpenSbc.Community.Application.ListJobApplications do
  @moduledoc false

  alias OpenSbc.Community.Application.{AuthorisePosting, JobApplicationRepository, JobRepository}
  alias OpenSbc.Community.Domain.{Job, RecordId}
  alias OpenSbc.FeatureFlags.Application.FeatureFlags

  def call(job_id, viewer) do
    ats_state = FeatureFlags.state("ats_applications")

    with {:ok, id} <- RecordId.parse(job_id),
         {:ok, job} <- JobRepository.impl().fetch(id),
         true <- Job.ats_enabled_for?(job, ats_state) || {:error, :not_found},
         {:ok, sandbox} <- AuthorisePosting.call(job.sandbox_id, viewer) do
      {:ok,
       %{
         job: job,
         sandbox: sandbox,
         applications: JobApplicationRepository.impl().list_for_job(job.id)
       }}
    end
  end
end
