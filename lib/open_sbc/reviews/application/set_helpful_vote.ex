defmodule OpenSbc.Reviews.Application.SetHelpfulVote do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Protection.Application.CheckRate
  alias OpenSbc.Reviews.Application.{ReviewAccess, ReviewRepository}
  alias OpenSbc.Reviews.Domain.ReviewPolicy

  @votes_per_window 60
  @window_seconds 600

  @spec call(term(), Viewer.t() | nil, :add | :remove) ::
          {:ok, %{sandbox_slug: String.t(), review_id: pos_integer()}}
          | {:error, :not_found | :forbidden | :rate_limited}
  def call(review_id, %Viewer{} = viewer, choice) when choice in [:add, :remove] do
    with {:ok, review, sandbox} <- ReviewAccess.written_review(review_id, viewer),
         true <- ReviewPolicy.can_vote?(review, viewer.id) || {:error, :forbidden},
         :ok <- CheckRate.call("review_vote", viewer.id, @votes_per_window, @window_seconds) do
      :ok = record(choice, review.id, viewer.id)
      {:ok, ReviewAccess.target(review, sandbox)}
    end
  end

  def call(_review_id, _viewer, _choice), do: {:error, :forbidden}

  defp record(:add, review_id, user_id),
    do:
      ReviewRepository.impl().add_vote(
        review_id,
        user_id,
        DateTime.utc_now() |> DateTime.truncate(:second)
      )

  defp record(:remove, review_id, user_id),
    do: ReviewRepository.impl().remove_vote(review_id, user_id)
end
