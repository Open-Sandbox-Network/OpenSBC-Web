defmodule OpenSbc.Community.Application.ShowJob do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.JobRepository
  alias OpenSbc.Community.Domain.{Job, RecordId, SandboxAuthority}
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.FeatureFlags.Application.FeatureFlags

  @spec call(term(), Viewer.t() | nil) :: {:ok, map()} | {:error, :not_found}
  def call(job_id, viewer) do
    with {:ok, id} <- RecordId.parse(job_id),
         {:ok, job} <- JobRepository.impl().fetch(id),
         {:ok, sandbox} <- FetchSandboxSummary.call(job.sandbox_id, viewer) do
      today = Date.utc_today()
      ats_state = FeatureFlags.state("ats_applications")
      job = Job.public_application_view(job, ats_state)

      {:ok,
       %{
         job: job,
         sandbox: sandbox,
         accepting: sandbox.published and Job.accepting?(job, today),
         can_manage: SandboxAuthority.can_publish?(sandbox),
         publishing_suspended: SandboxAuthority.suspended_owner?(sandbox)
       }}
    end
  end
end
