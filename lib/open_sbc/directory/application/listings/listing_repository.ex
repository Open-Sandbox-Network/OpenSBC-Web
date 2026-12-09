defmodule OpenSbc.Directory.Application.Listings.ListingRepository do
  @moduledoc false

  alias OpenSbc.Directory.Domain.Listings.{OwnedListing, Screenshot}

  @type create_facts :: %{owned_count: non_neg_integer(), name_taken: boolean()}
  @type create_block :: :limit_reached | :name_taken

  @callback owned_listings(user_id :: pos_integer()) :: [OwnedListing.t()]
  @callback owned_count(user_id :: pos_integer()) :: non_neg_integer()
  @callback create_facts(user_id :: pos_integer(), name :: String.t()) :: create_facts()
  @callback create(
              attributes :: map(),
              creator_id :: pos_integer(),
              decide :: (create_facts() -> create_block() | nil)
            ) :: {:ok, %{id: pos_integer(), slug: String.t()}} | {:error, create_block()}
  @callback name_taken?(name :: String.t(), except_sandbox_id :: pos_integer()) :: boolean()
  @callback update(
              sandbox_id :: pos_integer(),
              changes :: map(),
              codes :: [String.t()],
              actor_id :: pos_integer()
            ) :: :ok | {:error, :name_taken}
  @callback screenshots(sandbox_id :: pos_integer()) :: [Screenshot.t()]
  @callback screenshot_count(sandbox_id :: pos_integer()) :: non_neg_integer()
  @callback add_screenshot(
              sandbox_id :: pos_integer(),
              media_id :: String.t(),
              caption :: String.t() | nil,
              actor_id :: pos_integer(),
              max_per_listing :: pos_integer()
            ) :: :ok | {:error, :too_many}
  @callback remove_screenshot(
              sandbox_id :: pos_integer(),
              screenshot_id :: pos_integer(),
              actor_id :: pos_integer()
            ) :: :ok | {:error, :not_found}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
