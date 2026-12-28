defmodule OpenSbc.Community.Application.SubmitJobApplication do
  @moduledoc false

  alias OpenSbc.Community.Application.{JobApplicationRepository, JobRepository}
  alias OpenSbc.Community.Domain.{Job, JobApplication, RecordId}
  alias OpenSbc.FeatureFlags.Application.FeatureFlags
  alias OpenSbc.Protection.Application.CheckRate

  @applications_per_hour 3
  @applications_per_ip_per_hour 20

  def call(job_id, params, remote_ip) do
    ats_state = FeatureFlags.state("ats_applications")

    with {:ok, id} <- RecordId.parse(job_id),
         {:ok, job} <- JobRepository.impl().fetch(id),
         true <- Job.ats_enabled_for?(job, ats_state) || {:error, :not_enabled},
         true <- Job.accepting?(job, Date.utc_today()) || {:error, :closed},
         {:ok, fields} <- JobApplication.validate_submission(params),
         :ok <-
           CheckRate.call(
             "job-application-email",
             hash("#{job.id}:#{fields.candidate_email}"),
             @applications_per_hour,
             3600
           ),
         :ok <-
           CheckRate.call(
             "job-application-ip",
             remote_ip |> :inet.ntoa() |> List.to_string(),
             @applications_per_ip_per_hour,
             3600
           ),
         {:ok, application_id} <-
           JobApplicationRepository.impl().submit(Map.put(fields, :job_id, job.id)) do
      {:ok, application_id}
    end
  end

  defp hash(value), do: :crypto.hash(:sha256, value) |> Base.encode16(case: :lower)
end
