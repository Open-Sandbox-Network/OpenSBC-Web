defmodule OpenSbc.Profiles.Domain.Profile do
  @moduledoc false

  @max_lookup_length 64

  @enforce_keys [:id, :username]
  defstruct [
    :id,
    :username,
    :display_name,
    :bio,
    :avatar_file,
    :banner_file,
    :joined_at,
    :discord_name,
    initiative_member: false
  ]

  @type t :: %__MODULE__{
          id: pos_integer(),
          username: String.t(),
          display_name: String.t() | nil,
          bio: String.t() | nil,
          avatar_file: String.t() | nil,
          banner_file: String.t() | nil,
          joined_at: DateTime.t() | nil,
          discord_name: String.t() | nil,
          initiative_member: boolean()
        }

  @spec name(%{display_name: String.t() | nil, username: String.t()}) :: String.t()
  def name(%{display_name: display_name}) when is_binary(display_name) and display_name != "",
    do: display_name

  def name(%{username: username}), do: username

  @spec plausible_username?(term()) :: boolean()
  def plausible_username?(username) when is_binary(username),
    do: byte_size(username) >= 1 and byte_size(username) <= @max_lookup_length

  def plausible_username?(_username), do: false
end
