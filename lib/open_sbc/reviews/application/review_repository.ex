defmodule OpenSbc.Reviews.Application.ReviewRepository do
  @moduledoc false

  alias OpenSbc.Reviews.Domain.ReviewInput

  @callback save(
              sandbox_id :: pos_integer(),
              user_id :: pos_integer(),
              input :: ReviewInput.t(),
              now :: DateTime.t()
            ) :: :ok

  @callback delete(sandbox_id :: pos_integer(), user_id :: pos_integer()) :: :ok

  @callback add_vote(review_id :: pos_integer(), user_id :: pos_integer(), now :: DateTime.t()) ::
              :ok

  @callback remove_vote(review_id :: pos_integer(), user_id :: pos_integer()) :: :ok

  @callback save_response(
              review_id :: pos_integer(),
              responder_id :: pos_integer(),
              body :: String.t(),
              now :: DateTime.t()
            ) :: :ok

  @callback clear_response(review_id :: pos_integer()) :: :ok

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
