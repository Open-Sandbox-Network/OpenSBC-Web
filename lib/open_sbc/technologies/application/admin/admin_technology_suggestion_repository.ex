defmodule OpenSbc.Technologies.Application.Admin.AdminTechnologySuggestionRepository do
  @moduledoc false

  @type row :: %{
          id: pos_integer(),
          status: String.t(),
          note: String.t() | nil,
          source_url: String.t() | nil,
          decline_reason: String.t() | nil,
          proposed_name: String.t() | nil,
          proposed_slug: String.t() | nil,
          inserted_at: DateTime.t(),
          reviewed_at: DateTime.t() | nil,
          votes: non_neg_integer(),
          reviewer: String.t() | nil,
          author: %{id: pos_integer(), username: String.t()},
          sandbox: %{id: pos_integer(), slug: String.t(), name: String.t()},
          technology: String.t() | nil,
          slug_match: String.t() | nil,
          category_id: pos_integer() | nil,
          category: String.t() | nil,
          resolved: String.t() | nil
        }

  @type suggestion :: %{
          id: pos_integer(),
          sandbox_id: pos_integer(),
          technology_id: pos_integer() | nil,
          proposed_name: String.t() | nil,
          proposed_slug: String.t() | nil,
          category_id: pos_integer() | nil,
          status: String.t()
        }

  @callback list(status :: String.t(), offset :: non_neg_integer(), limit :: pos_integer()) ::
              [row()]
  @callback transaction((-> {:ok, term()} | {:error, term()})) :: {:ok, term()} | {:error, term()}
  @callback suggestion(id :: pos_integer()) :: {:ok, suggestion()} | {:error, :not_found}
  @callback category_exists?(id :: pos_integer()) :: boolean()
  @callback technology_by_slug(slug :: String.t()) :: pos_integer() | nil
  @callback insert_technology(
              name :: String.t(),
              slug :: String.t(),
              icon_media_id :: String.t() | nil,
              actor_id :: pos_integer()
            ) :: {:ok, pos_integer()}
  @callback link_category(technology_id :: pos_integer(), category_id :: pos_integer()) :: :ok
  @callback assign(
              sandbox_id :: pos_integer(),
              technology_id :: pos_integer(),
              category_id :: pos_integer() | nil,
              actor_id :: pos_integer()
            ) :: :ok
  @callback mark_approved(
              id :: pos_integer(),
              technology_id :: pos_integer(),
              category_id :: pos_integer() | nil,
              actor_id :: pos_integer(),
              now :: DateTime.t()
            ) :: :ok
  @callback decline(
              id :: pos_integer(),
              reason :: String.t() | nil,
              actor_id :: pos_integer(),
              now :: DateTime.t()
            ) :: :ok | {:error, :not_found | :not_pending}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
