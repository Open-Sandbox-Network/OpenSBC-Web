defmodule OpenSbc.Community.Application.SubmitJobApplication do
  @moduledoc false

  alias OpenSbc.Community.Application.{JobApplicationRepository, ShowJob}
  alias OpenSbc.Community.Domain.JobApplication
  alias OpenSbc.Mail.Application.SendMessage
  alias OpenSbc.Mail.Domain.Message
  alias OpenSbc.Protection.Application.CheckRate

  @applications_per_recipient_per_hour 3
  @applications_per_ip_per_hour 20
  @confirmation_lifetime_seconds 3600

  def call(job_id, params, client_ip, link_for)
      when is_binary(client_ip) and is_function(link_for, 1) do
    with {:ok, %{job: job, accepting: accepting?}} <- ShowJob.call(job_id, nil),
         true <- job.ats_enabled || {:error, :not_enabled},
         true <- accepting? || {:error, :closed},
         {:ok, fields} <- JobApplication.validate_submission(params),
         :ok <-
           CheckRate.call(
             "job-application-email",
             hash("#{job.id}:#{fields.candidate_email}"),
             @applications_per_recipient_per_hour,
             3600
           ),
         :ok <-
           CheckRate.call(
             "job-application-ip",
             client_ip,
             @applications_per_ip_per_hour,
             3600
           ),
         {:ok, token, digest} <- verification_token(),
         :ok <-
           JobApplicationRepository.impl().stage(
             Map.put(fields, :job_id, job.id),
             digest,
             DateTime.add(DateTime.utc_now(:second), @confirmation_lifetime_seconds, :second)
           ),
         :ok <-
           deliver_confirmation(
             fields.candidate_email,
             job.title,
             link_for.(token),
             digest
           ) do
      {:ok, :verification_sent}
    end
  end

  def call(_job_id, _params, _client_ip, _link_for), do: {:error, :invalid_request}

  defp verification_token do
    token = :crypto.strong_rand_bytes(32) |> Base.url_encode64(padding: false)
    digest = :crypto.hash(:sha256, token) |> Base.encode16(case: :lower)
    {:ok, token, digest}
  end

  defp hash(value), do: :crypto.hash(:sha256, value) |> Base.encode16(case: :lower)

  defp deliver_confirmation(email, job_title, link, digest) do
    message = %Message{
      to: email,
      subject: "Confirm your application for #{job_title}",
      text: """
      Confirm your email address to send your application for #{job_title} to the hiring team:

      #{link}

      This link works for one hour. If you did not apply, you can ignore this message.
      """
    }

    case SendMessage.call(message) do
      :ok ->
        :ok

      {:error, _reason} ->
        JobApplicationRepository.impl().delete_pending(digest)
        {:error, :delivery_failed}
    end
  end
end
