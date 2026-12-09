defmodule OpenSbc.Records.Application.SuggestionRepository do
  @moduledoc false

  @type status :: :pending | :approved | :declined

  @type suggestion :: %{
          id: pos_integer(),
          sandbox_id: pos_integer(),
          sandbox_name: String.t(),
          sandbox_slug: String.t(),
          username: String.t(),
          title: String.t(),
          body: String.t() | nil,
          occurred_on: Date.t() | nil,
          status: status(),
          inserted_at: DateTime.t()
        }

  @type new_suggestion :: %{
          sandbox_id: pos_integer(),
          user_id: pos_integer(),
          title: String.t(),
          body: String.t() | nil,
          occurred_on: Date.t() | nil
        }

  @callback add(new_suggestion(), DateTime.t()) :: :ok
  @callback get(term()) :: suggestion() | nil
  @callback pending() :: [suggestion()]
  @callback pending_count_for(pos_integer(), pos_integer()) :: non_neg_integer()
  @callback resolve(pos_integer(), :approved | :declined, pos_integer(), DateTime.t()) :: :ok

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
