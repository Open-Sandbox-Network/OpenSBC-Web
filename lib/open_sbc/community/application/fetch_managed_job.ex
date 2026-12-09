defmodule OpenSbc.Community.Application.FetchManagedJob do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.{AuthorisePosting, JobRepository}
  alias OpenSbc.Community.Domain.{RecordId, SandboxAuthority}

  @spec call(term(), Viewer.t() | nil) ::
          {:ok, %{job: map(), sandbox: map()}} | {:error, :not_found | :forbidden}
  def call(job_id, viewer) do
    with {:ok, viewer} <- SandboxAuthority.signed_in(viewer),
         {:ok, id} <- RecordId.parse(job_id),
         {:ok, job} <- JobRepository.impl().fetch(id),
         {:ok, sandbox} <- AuthorisePosting.call(job.sandbox_id, viewer) do
      {:ok, %{job: job, sandbox: sandbox}}
    end
  end
end
