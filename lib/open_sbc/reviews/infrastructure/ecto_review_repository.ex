defmodule OpenSbc.Reviews.Infrastructure.EctoReviewRepository do
  @moduledoc false

  @behaviour OpenSbc.Reviews.Application.ReviewRepository

  import Ecto.Query

  alias OpenSbc.Repo
  alias OpenSbc.Reviews.Domain.ReviewInput
  alias OpenSbc.Reviews.Infrastructure.{ReviewRecord, ReviewVoteRecord}

  @replaced_on_save [
    :rating,
    :title,
    :body,
    :pros,
    :cons,
    :personal_experience,
    :written_at,
    :updated_at
  ]

  @impl true
  def save(sandbox_id, user_id, %ReviewInput{} = input, now) do
    Repo.insert!(
      %ReviewRecord{
        sandbox_id: sandbox_id,
        user_id: user_id,
        rating: input.rating,
        title: input.title,
        body: input.body,
        pros: input.pros,
        cons: input.cons,
        personal_experience: input.personal_experience,
        written_at: now,
        inserted_at: now,
        updated_at: now
      },
      on_conflict: {:replace, @replaced_on_save},
      conflict_target: [:sandbox_id, :user_id]
    )

    :ok
  end

  @impl true
  def delete(sandbox_id, user_id) do
    Repo.delete_all(
      from r in ReviewRecord, where: r.sandbox_id == ^sandbox_id and r.user_id == ^user_id
    )

    :ok
  end

  @impl true
  def add_vote(review_id, user_id, now) do
    Repo.insert_all(
      ReviewVoteRecord,
      [%{review_id: review_id, user_id: user_id, inserted_at: now}],
      on_conflict: :nothing
    )

    :ok
  end

  @impl true
  def remove_vote(review_id, user_id) do
    Repo.delete_all(
      from v in ReviewVoteRecord, where: v.review_id == ^review_id and v.user_id == ^user_id
    )

    :ok
  end

  @impl true
  def save_response(review_id, responder_id, body, now) do
    update_review(review_id,
      owner_response: body,
      owner_response_by_id: responder_id,
      owner_response_at: now,
      updated_at: now
    )
  end

  @impl true
  def clear_response(review_id) do
    update_review(review_id,
      owner_response: nil,
      owner_response_by_id: nil,
      owner_response_at: nil,
      updated_at: DateTime.utc_now() |> DateTime.truncate(:second)
    )
  end

  defp update_review(review_id, changes) do
    Repo.update_all(from(r in ReviewRecord, where: r.id == ^review_id), set: changes)
    :ok
  end
end
