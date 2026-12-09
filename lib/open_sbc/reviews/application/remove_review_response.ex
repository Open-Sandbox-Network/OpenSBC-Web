defmodule OpenSbc.Reviews.Application.RemoveReviewResponse do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.RecordOwnerActivity
  alias OpenSbc.Reviews.Application.{ReviewAccess, ReviewRepository}

  @spec call(term(), Viewer.t() | nil) ::
          {:ok, %{sandbox_slug: String.t(), review_id: pos_integer()}}
          | {:error, :not_found | :forbidden}
  def call(review_id, %Viewer{} = viewer) do
    with {:ok, review, sandbox} <- ReviewAccess.respondable_review(review_id, viewer) do
      if review.owner_response do
        :ok = ReviewRepository.impl().clear_response(review.id)

        RecordOwnerActivity.call(
          viewer,
          sandbox.id,
          "delete_review_response",
          "review",
          review.id,
          "reviewer:#{review.user_id}"
        )
      end

      {:ok, ReviewAccess.target(review, sandbox)}
    end
  end

  def call(_review_id, _viewer), do: {:error, :forbidden}
end
