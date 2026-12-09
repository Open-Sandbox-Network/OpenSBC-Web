defmodule OpenSbc.Community.Application.ListJobBoard do
  @moduledoc false

  alias OpenSbc.Community.Application.JobRepository
  alias OpenSbc.Community.Domain.{Job, Paging}
  alias OpenSbc.Input.Domain.Excerpt

  @per_page 20
  @preview_length 220

  @spec call(term(), pos_integer()) :: {:ok, map()}
  def call(position, page) do
    today = Date.utc_today()
    position = if Job.position?(position), do: position, else: nil
    repository = JobRepository.impl()

    {jobs, has_next} =
      position
      |> repository.board(today, Paging.offset(page, @per_page), @per_page + 1)
      |> Paging.split(@per_page)

    counts = repository.board_position_counts(today)

    {:ok,
     %{
       jobs: Enum.map(jobs, &present/1),
       has_next: has_next,
       position: position,
       positions: Job.position_filters(counts),
       total: counts |> Map.values() |> Enum.sum()
     }}
  end

  defp present(job),
    do: Map.put(job, :preview, Excerpt.from_markdown(job.description, @preview_length))
end
