defmodule OpenSbc.Reviews.Application.ReviewAccess do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbc.Reviews.Application.ReviewReader
  alias OpenSbc.Reviews.Domain.{RecordId, Review, ReviewPolicy}

  @spec written_review(term(), Viewer.t() | nil) ::
          {:ok, Review.t(), SandboxSummary.t()} | {:error, :not_found}
  def written_review(review_id, viewer) do
    with {:ok, id} <- RecordId.parse(review_id),
         {:ok, review} <- ReviewReader.impl().review(id, viewer && viewer.id),
         true <- Review.written?(review) || {:error, :not_found},
         {:ok, sandbox} <- FetchSandboxSummary.call(review.sandbox_id, viewer) do
      {:ok, review, sandbox}
    end
  end

  @spec respondable_review(term(), Viewer.t()) ::
          {:ok, Review.t(), SandboxSummary.t()} | {:error, :not_found | :forbidden}
  def respondable_review(review_id, %Viewer{} = viewer) do
    with {:ok, review, sandbox} <- written_review(review_id, viewer),
         true <- ReviewPolicy.can_respond?(sandbox, viewer.id) || {:error, :forbidden} do
      {:ok, review, sandbox}
    end
  end

  @spec target(Review.t(), SandboxSummary.t()) :: %{
          sandbox_slug: String.t(),
          review_id: pos_integer()
        }
  def target(%Review{id: review_id}, %SandboxSummary{slug: slug}),
    do: %{sandbox_slug: slug, review_id: review_id}
end
