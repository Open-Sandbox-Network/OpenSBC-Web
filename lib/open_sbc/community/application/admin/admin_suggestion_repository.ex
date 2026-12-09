defmodule OpenSbc.Community.Application.Admin.AdminSuggestionRepository do
  @moduledoc false

  @type row :: %{
          id: pos_integer(),
          title: String.t(),
          details: String.t(),
          source_url: String.t() | nil,
          status: String.t(),
          votes: non_neg_integer(),
          inserted_at: DateTime.t(),
          reviewed_at: DateTime.t() | nil,
          reviewer: String.t() | nil,
          sandbox: %{id: pos_integer(), slug: String.t(), name: String.t()},
          user: %{id: pos_integer(), username: String.t()}
        }

  @callback list(
              status :: String.t(),
              query :: String.t(),
              offset :: non_neg_integer(),
              limit :: pos_integer()
            ) :: [row()]
  @callback decide(
              id :: pos_integer(),
              status :: String.t(),
              actor_id :: pos_integer(),
              now :: DateTime.t()
            ) :: :ok | {:error, :not_found | :not_pending}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
