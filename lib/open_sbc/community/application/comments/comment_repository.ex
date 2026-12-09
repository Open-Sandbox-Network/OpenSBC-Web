defmodule OpenSbc.Community.Application.Comments.CommentRepository do
  @moduledoc false

  @type listed_comment :: %{
          id: pos_integer(),
          body: String.t(),
          at: DateTime.t(),
          author_id: pos_integer(),
          username: String.t(),
          display_name: String.t() | nil,
          avatar_file: String.t() | nil
        }

  @type stored_comment :: %{
          id: pos_integer(),
          sandbox_id: pos_integer(),
          user_id: pos_integer(),
          body: String.t()
        }

  @callback page(sandbox_id :: pos_integer(), offset :: non_neg_integer(), limit :: pos_integer()) ::
              [listed_comment()]
  @callback count(sandbox_id :: pos_integer()) :: non_neg_integer()
  @callback insert(%{sandbox_id: pos_integer(), user_id: pos_integer(), body: String.t()}) ::
              {:ok, pos_integer()}
  @callback get(id :: pos_integer()) :: stored_comment() | nil
  @callback delete(id :: pos_integer()) :: :ok

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
