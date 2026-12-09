defmodule OpenSbc.Community.Application.SuggestionRepository do
  @moduledoc false

  @type suggestion :: %{
          id: pos_integer(),
          title: String.t(),
          details: String.t(),
          source_url: String.t() | nil,
          status: String.t(),
          inserted_at: DateTime.t(),
          reviewed_at: DateTime.t() | nil,
          author_username: String.t(),
          author_name: String.t(),
          votes: non_neg_integer(),
          voted: boolean()
        }

  @callback pending(
              sandbox_id :: pos_integer(),
              viewer_id :: pos_integer() | nil,
              offset :: non_neg_integer(),
              limit :: pos_integer()
            ) :: [suggestion()]
  @callback recently_decided(
              sandbox_id :: pos_integer(),
              since :: DateTime.t(),
              limit :: pos_integer()
            ) :: [suggestion()]
  @callback fetch(id :: pos_integer()) ::
              {:ok, %{id: pos_integer(), sandbox_id: pos_integer(), status: String.t()}}
              | {:error, :not_found}
  @callback insert(map()) :: {:ok, pos_integer()}
  @callback add_vote(suggestion_id :: pos_integer(), user_id :: pos_integer()) :: :ok
  @callback remove_vote(suggestion_id :: pos_integer(), user_id :: pos_integer()) :: :ok

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
