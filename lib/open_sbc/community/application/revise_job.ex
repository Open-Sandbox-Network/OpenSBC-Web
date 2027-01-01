defmodule OpenSbc.Community.Application.ReviseJob do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.{FetchManagedJob, JobRepository}
  alias OpenSbc.Community.Domain.{Job, SandboxAuthority}
  alias OpenSbc.Directory.Application.RecordOwnerActivity
  alias OpenSbc.FeatureFlags.Application.FeatureFlags

  @spec call(term(), Viewer.t() | nil, map()) ::
          {:ok, %{sandbox: map(), job_id: pos_integer()}}
          | {:error, :not_found | :forbidden | {:invalid, list()}}
  def call(job_id, viewer, params) do
    ats_state = FeatureFlags.state("ats_applications")

    with {:ok, %{job: job, sandbox: sandbox}} <- FetchManagedJob.call(job_id, viewer),
         {:ok, fields} <- Job.validate(params, ats_state),
         :ok <- JobRepository.impl().update(job.id, fields) do
      if SandboxAuthority.records_owner_activity?(sandbox) do
        RecordOwnerActivity.call(viewer, sandbox.id, "edit_job", "job", job.id)
      end

      {:ok, %{sandbox: sandbox, job_id: job.id}}
    end
  end
end
