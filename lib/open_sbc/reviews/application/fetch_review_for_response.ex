defmodule OpenSbc.Reviews.Application.FetchReviewForResponse do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbc.Reviews.Application.ReviewAccess
  alias OpenSbc.Reviews.Domain.Review

  @spec call(term(), Viewer.t() | nil) ::
          {:ok, %{review: Review.t(), sandbox: SandboxSummary.t()}}
          | {:error, :not_found | :forbidden}
  def call(review_id, %Viewer{} = viewer) do
    with {:ok, review, sandbox} <- ReviewAccess.respondable_review(review_id, viewer) do
      {:ok, %{review: review, sandbox: sandbox}}
    end
  end

  def call(_review_id, _viewer), do: {:error, :forbidden}
end
