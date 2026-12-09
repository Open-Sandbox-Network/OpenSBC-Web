defmodule OpenSbc.Community.Application.DeleteJob do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.{FetchManagedJob, JobRepository}
  alias OpenSbc.Community.Domain.SandboxAuthority
  alias OpenSbc.Directory.Application.RecordOwnerActivity

  @spec call(term(), Viewer.t() | nil) :: {:ok, map()} | {:error, :not_found | :forbidden}
  def call(job_id, viewer) do
    with {:ok, %{job: job, sandbox: sandbox}} <- FetchManagedJob.call(job_id, viewer),
         :ok <- JobRepository.impl().delete(job.id) do
      if SandboxAuthority.records_owner_activity?(sandbox) do
        RecordOwnerActivity.call(viewer, sandbox.id, "delete_job", "job", job.id)
      end

      {:ok, sandbox}
    end
  end
end
