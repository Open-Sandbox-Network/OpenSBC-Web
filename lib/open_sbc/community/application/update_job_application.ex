defmodule OpenSbc.Community.Application.UpdateJobApplication do
  @moduledoc false

  alias OpenSbc.Community.Application.{AuthorisePosting, JobApplicationRepository, JobRepository}
  alias OpenSbc.Community.Domain.{Job, JobApplication, RecordId}
  alias OpenSbc.FeatureFlags.Application.FeatureFlags

  def call(job_id, application_id, viewer, params) do
    ats_state = FeatureFlags.state("ats_applications")

    with {:ok, job_id} <- RecordId.parse(job_id),
         {:ok, application_id} <- RecordId.parse(application_id),
         {:ok, job} <- JobRepository.impl().fetch(job_id),
         true <- Job.ats_enabled_for?(job, ats_state) || {:error, :not_found},
         {:ok, _sandbox} <- AuthorisePosting.call(job.sandbox_id, viewer),
         {:ok, fields} <- JobApplication.validate_review(params),
         :ok <-
           JobApplicationRepository.impl().update_review(job.id, application_id, fields) do
      :ok
    end
  end
end
