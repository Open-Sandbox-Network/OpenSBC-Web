defmodule OpenSbc.Community.Application.SubmitJobApplication do
  @moduledoc false

  alias OpenSbc.Community.Application.{JobApplicationRepository, ShowJob}
  alias OpenSbc.Community.Domain.JobApplication
  alias OpenSbc.Protection.Application.CheckRate

  @applications_per_hour 3
  @applications_per_ip_per_hour 20

  def call(job_id, params, remote_ip) do
    with {:ok, %{job: job, accepting: accepting?}} <- ShowJob.call(job_id, nil),
         true <- job.ats_enabled || {:error, :not_enabled},
         true <- accepting? || {:error, :closed},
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
