defmodule OpenSbc.Reviews.Application.ReviewReader do
  @moduledoc false

  alias OpenSbc.Reviews.Domain.{Review, ReviewEmbed, ReviewFilter}

  @callback distribution(sandbox_id :: pos_integer()) :: %{pos_integer() => non_neg_integer()}

  @callback featured(
              sandbox_id :: pos_integer(),
              viewer_id :: pos_integer() | nil,
              limit :: pos_integer()
            ) :: [Review.t()]

  @callback page(
              sandbox_id :: pos_integer(),
              filter :: ReviewFilter.t(),
              viewer_id :: pos_integer() | nil,
              excluded_ids :: [pos_integer()],
              limit :: pos_integer(),
              offset :: non_neg_integer()
            ) :: [Review.t()]

  @callback review(review_id :: pos_integer(), viewer_id :: pos_integer() | nil) ::
              {:ok, Review.t()} | {:error, :not_found}

  @callback by_author(sandbox_id :: pos_integer(), user_id :: pos_integer()) :: Review.t() | nil

  @callback embed(sandbox_id :: pos_integer(), limit :: pos_integer()) ::
              {:ok, ReviewEmbed.t()} | {:error, :not_found}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
