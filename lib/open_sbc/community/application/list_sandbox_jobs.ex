defmodule OpenSbc.Community.Application.ListSandboxJobs do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.JobRepository
  alias OpenSbc.Community.Domain.{Paging, SandboxAuthority}
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Input.Domain.Excerpt

  @per_page 10
  @preview_length 300

  @spec call(String.t(), Viewer.t() | nil, boolean(), pos_integer()) ::
          {:ok, map()} | {:error, :not_found}
  def call(slug, viewer, show_all?, page) do
    with {:ok, sandbox} <- FetchSandboxSummary.call(slug, viewer) do
      repository = JobRepository.impl()

      {jobs, has_next} =
        sandbox.id
        |> repository.list_for_sandbox(show_all?, Paging.offset(page, @per_page), @per_page + 1)
        |> Paging.split(@per_page)

      {:ok,
       %{
         sandbox: sandbox,
         jobs: Enum.map(jobs, &present/1),
         has_next: has_next,
         show_all: show_all?,
         not_open_count: repository.count_not_open(sandbox.id),
         can_post: SandboxAuthority.can_publish?(sandbox),
         publishing_suspended: SandboxAuthority.suspended_owner?(sandbox)
       }}
    end
  end

  defp present(job),
    do: Map.put(job, :preview, Excerpt.from_markdown(job.description, @preview_length))
end
