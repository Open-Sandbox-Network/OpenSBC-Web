defmodule OpenSbc.Profiles.Application.ProfileRepository do
  @moduledoc false

  alias OpenSbc.Profiles.Domain.{PeopleFilters, Person, Profile}

  @type sandbox :: %{
          id: pos_integer(),
          slug: String.t(),
          name: String.t(),
          icon_file: String.t() | nil,
          published: boolean()
        }

  @type sandbox_entry :: %{
          sandbox: sandbox(),
          favourite: boolean(),
          sandbox_username: String.t() | nil,
          profile_url: String.t() | nil
        }

  @type review :: %{
          id: pos_integer(),
          rating: integer(),
          title: String.t() | nil,
          excerpt: String.t(),
          written_at: DateTime.t(),
          sandbox: %{
            id: pos_integer(),
            slug: String.t(),
            name: String.t(),
            published: boolean(),
            icon_file: String.t() | nil
          }
        }

  @type editable :: %{
          display_name: String.t() | nil,
          bio: String.t() | nil,
          avatar_file: String.t() | nil,
          banner_file: String.t() | nil
        }

  @type icon_choice :: %{id: pos_integer(), name: String.t(), icon_file: String.t() | nil}

  @type changes :: %{
          required(:display_name) => String.t() | nil,
          required(:bio) => String.t() | nil,
          optional(:avatar_media_id) => String.t() | nil,
          optional(:banner_media_id) => String.t() | nil
        }

  @callback profile_by_username(String.t()) :: {:ok, Profile.t()} | {:error, :not_found}
  @callback joined_at(user_id :: pos_integer()) :: DateTime.t() | nil
  @callback owned_sandboxes(user_id :: pos_integer(), include_hidden :: boolean()) :: [sandbox()]
  @callback sandbox_entries(user_id :: pos_integer(), include_hidden :: boolean()) ::
              [sandbox_entry()]
  @callback written_reviews(user_id :: pos_integer(), limit :: pos_integer(), boolean()) ::
              {[review()], total :: non_neg_integer()}
  @callback editable_profile(user_id :: pos_integer()) :: {:ok, editable()} | {:error, :not_found}
  @callback owned_sandbox_icons(user_id :: pos_integer()) :: [icon_choice()]
  @callback owned_sandbox_icon(user_id :: pos_integer(), sandbox_id :: pos_integer()) ::
              {:ok, media_id :: String.t()} | {:error, :not_found}
  @callback update_profile(user_id :: pos_integer(), changes()) :: :ok
  @callback search_people(
              filters :: PeopleFilters.t(),
              offset :: non_neg_integer(),
              pos_integer()
            ) ::
              {[Person.row()], total :: non_neg_integer()}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
