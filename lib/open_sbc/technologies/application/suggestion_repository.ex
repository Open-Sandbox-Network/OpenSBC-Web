defmodule OpenSbc.Technologies.Application.SuggestionRepository do
  @moduledoc false

  alias OpenSbc.Technologies.Domain.Suggestion

  @type new_suggestion :: %{
          sandbox_id: pos_integer(),
          user_id: pos_integer(),
          technology_id: pos_integer() | nil,
          proposed_name: String.t() | nil,
          proposed_slug: String.t() | nil,
          category_id: pos_integer() | nil,
          note: String.t() | nil,
          source_url: String.t() | nil
        }

  @callback list_open(
              sandbox_id :: pos_integer(),
              viewer_id :: pos_integer() | nil,
              limit :: pos_integer()
            ) :: [Suggestion.t()]
  @callback latest_at(user_id :: pos_integer()) :: DateTime.t() | nil
  @callback insert(new_suggestion()) :: :ok
  @callback fetch_state(id :: pos_integer()) ::
              {:ok, %{sandbox_id: pos_integer(), status: String.t()}} | {:error, :not_found}
  @callback add_vote(suggestion_id :: pos_integer(), user_id :: pos_integer()) :: :ok
  @callback remove_vote(suggestion_id :: pos_integer(), user_id :: pos_integer()) :: :ok

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
