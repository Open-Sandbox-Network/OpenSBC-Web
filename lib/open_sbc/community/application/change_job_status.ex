defmodule OpenSbc.Community.Application.ChangeJobStatus do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.{FetchManagedJob, JobRepository}
  alias OpenSbc.Community.Domain.{Job, SandboxAuthority}
  alias OpenSbc.Directory.Application.RecordOwnerActivity

  @spec call(term(), Viewer.t() | nil, term()) ::
          {:ok, %{sandbox: map(), job_id: pos_integer(), status: String.t()}}
          | {:error, :not_found | :forbidden | {:invalid, list()}}
  def call(job_id, viewer, status) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)

    with {:ok, %{job: job, sandbox: sandbox}} <- FetchManagedJob.call(job_id, viewer),
         {:ok, change} <- Job.change_status(job, status, now),
         :ok <- JobRepository.impl().update(job.id, change) do
      if SandboxAuthority.records_owner_activity?(sandbox) do
        RecordOwnerActivity.call(
          viewer,
          sandbox.id,
          Job.status_action(change.status),
          "job",
          job.id
        )
      end

      {:ok, %{sandbox: sandbox, job_id: job.id, status: change.status}}
    end
  end
end
