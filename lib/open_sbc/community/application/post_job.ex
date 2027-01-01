defmodule OpenSbc.Community.Application.PostJob do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.{AuthorisePosting, JobRepository}
  alias OpenSbc.Community.Domain.{Job, SandboxAuthority}
  alias OpenSbc.Directory.Application.RecordOwnerActivity
  alias OpenSbc.FeatureFlags.Application.FeatureFlags

  @spec call(String.t(), Viewer.t() | nil, map()) ::
          {:ok, %{sandbox: map(), job_id: pos_integer()}}
          | {:error, :not_found | :forbidden | :rate_limited | {:invalid, list()}}
  def call(slug, viewer, params) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)
    ats_state = FeatureFlags.state("ats_applications", now)

    with {:ok, sandbox} <- AuthorisePosting.call(slug, viewer),
         {:ok, fields} <- Job.validate(params, ats_state),
         :ok <- check_cooldown(sandbox.id, viewer.id, now),
         {:ok, job_id} <-
           JobRepository.impl().insert(
             Map.merge(fields, %{sandbox_id: sandbox.id, author_id: viewer.id, status: "open"})
           ) do
      if SandboxAuthority.records_owner_activity?(sandbox) do
        RecordOwnerActivity.call(viewer, sandbox.id, "create_job", "job", job_id)
      end

      {:ok, %{sandbox: sandbox, job_id: job_id}}
    end
  end

  defp check_cooldown(sandbox_id, author_id, now) do
    latest = JobRepository.impl().latest_created_at(sandbox_id, author_id)
    if Job.cooling_down?(latest, now), do: {:error, :rate_limited}, else: :ok
  end
end
