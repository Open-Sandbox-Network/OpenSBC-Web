defmodule OpenSbc.Reviews.Application.RespondToReview do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.RecordOwnerActivity
  alias OpenSbc.Protection.Application.CheckRate
  alias OpenSbc.Reviews.Application.{ReviewAccess, ReviewRepository}
  alias OpenSbc.Reviews.Domain.ResponseInput

  @saves_per_window 30
  @window_seconds 3600

  @spec call(term(), Viewer.t() | nil, term()) ::
          {:ok, %{sandbox_slug: String.t(), review_id: pos_integer()}}
          | {:error, :not_found | :forbidden | :rate_limited | {:invalid, [{:body, String.t()}]}}
  def call(review_id, %Viewer{} = viewer, text) do
    with {:ok, review, sandbox} <- ReviewAccess.respondable_review(review_id, viewer),
         {:ok, body} <- ResponseInput.validate(text),
         :ok <- CheckRate.call("review_response", viewer.id, @saves_per_window, @window_seconds) do
      now = DateTime.utc_now() |> DateTime.truncate(:second)
      :ok = ReviewRepository.impl().save_response(review.id, viewer.id, body, now)

      RecordOwnerActivity.call(
        viewer,
        sandbox.id,
        "respond_review",
        "review",
        review.id,
        "reviewer:#{review.user_id}"
      )

      {:ok, ReviewAccess.target(review, sandbox)}
    end
  end

  def call(_review_id, _viewer, _text), do: {:error, :forbidden}
end
