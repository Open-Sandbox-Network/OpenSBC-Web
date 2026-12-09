defmodule OpenSbc.Reviews.Application.ListSandboxReviews do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbc.Reviews.Application.ReviewReader
  alias OpenSbc.Reviews.Domain.{RatingSummary, Review, ReviewFilter, ReviewPolicy}

  @per_page 20
  @featured_limit 5

  @type result :: %{
          sandbox: SandboxSummary.t(),
          summary: RatingSummary.t(),
          filter: ReviewFilter.t(),
          featured: [Review.t()],
          reviews: [Review.t()],
          has_next: boolean(),
          own_review: Review.t() | nil,
          can_respond: boolean()
        }

  @spec call(String.t(), Viewer.t() | nil, map()) :: {:ok, result()} | {:error, :not_found}
  def call(slug, viewer, params) when is_map(params) do
    with {:ok, sandbox} <- FetchSandboxSummary.call(slug, viewer) do
      reader = ReviewReader.impl()
      viewer_id = viewer && viewer.id
      filter = ReviewFilter.from_params(params)
      unfiltered? = not ReviewFilter.filtered?(filter)

      featured =
        if unfiltered?, do: reader.featured(sandbox.id, viewer_id, @featured_limit), else: []

      offset = (filter.page - 1) * @per_page

      rows =
        reader.page(
          sandbox.id,
          filter,
          viewer_id,
          Enum.map(featured, & &1.id),
          @per_page + 1,
          offset
        )

      summary =
        RatingSummary.new(
          sandbox.average_rating,
          sandbox.rating_count,
          sandbox.review_count,
          reader.distribution(sandbox.id)
        )

      {:ok,
       %{
         sandbox: sandbox,
         summary: summary,
         filter: filter,
         featured: if(filter.page == 1, do: featured, else: []),
         reviews: Enum.take(rows, @per_page),
         has_next: length(rows) > @per_page,
         own_review: viewer_id && reader.by_author(sandbox.id, viewer_id),
         can_respond: ReviewPolicy.can_respond?(sandbox, viewer_id)
       }}
    end
  end
end
