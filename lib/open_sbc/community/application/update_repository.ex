defmodule OpenSbc.Community.Application.UpdateRepository do
  @moduledoc false

  @type update :: %{
          id: pos_integer(),
          sandbox_id: pos_integer(),
          author_id: pos_integer(),
          title: String.t(),
          content: String.t(),
          status: String.t(),
          cover_media_id: String.t() | nil,
          cover_file: String.t() | nil,
          cover_original_file: String.t() | nil,
          published_at: DateTime.t() | nil,
          inserted_at: DateTime.t(),
          updated_at: DateTime.t(),
          author_username: String.t(),
          author_name: String.t(),
          comment_count: non_neg_integer()
        }

  @type feed_item :: %{
          id: pos_integer(),
          title: String.t(),
          content: String.t(),
          published_at: DateTime.t() | nil,
          inserted_at: DateTime.t(),
          sandbox_name: String.t(),
          sandbox_slug: String.t(),
          author_username: String.t(),
          author_display_name: String.t() | nil
        }

  @callback list_for_sandbox(
              sandbox_id :: pos_integer(),
              include_drafts :: boolean(),
              offset :: non_neg_integer(),
              limit :: pos_integer()
            ) :: [update()]
  @callback fetch(id :: pos_integer()) :: {:ok, update()} | {:error, :not_found}
  @callback fetch_in_sandbox(id :: pos_integer(), sandbox_id :: pos_integer()) ::
              {:ok, update()} | {:error, :not_found}
  @callback latest_created_at(sandbox_id :: pos_integer(), author_id :: pos_integer()) ::
              DateTime.t() | nil
  @callback insert(map()) :: {:ok, pos_integer()}
  @callback update(id :: pos_integer(), map()) :: :ok | {:error, :not_found}
  @callback delete(id :: pos_integer()) :: :ok
  @callback feed(limit :: pos_integer()) :: [feed_item()]

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
