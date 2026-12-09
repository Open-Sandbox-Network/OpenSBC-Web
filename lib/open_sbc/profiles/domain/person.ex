defmodule OpenSbc.Profiles.Domain.Person do
  @moduledoc false

  alias OpenSbc.Input.Domain.Excerpt
  alias OpenSbc.Profiles.Domain.FormText

  @bio_excerpt_length 160
  @max_query_length 80

  @enforce_keys [:id, :username]
  defstruct [
    :id,
    :username,
    :display_name,
    :avatar_file,
    bio_excerpt: "",
    initiative_member: false,
    vouch_count: 0
  ]

  @type t :: %__MODULE__{
          id: pos_integer(),
          username: String.t(),
          display_name: String.t() | nil,
          avatar_file: String.t() | nil,
          bio_excerpt: String.t(),
          initiative_member: boolean(),
          vouch_count: non_neg_integer()
        }

  @type row :: %{
          id: pos_integer(),
          username: String.t(),
          display_name: String.t() | nil,
          avatar_file: String.t() | nil,
          bio: String.t() | nil,
          initiative_member: boolean(),
          vouch_count: non_neg_integer()
        }

  @spec from_row(row()) :: t()
  def from_row(row) do
    %__MODULE__{
      id: row.id,
      username: row.username,
      display_name: row.display_name,
      avatar_file: row.avatar_file,
      bio_excerpt: Excerpt.from_markdown(row.bio, @bio_excerpt_length),
      initiative_member: row.initiative_member,
      vouch_count: row.vouch_count
    }
  end

  @spec search_query(term()) :: String.t()
  def search_query(value) do
    case FormText.clean(value, :line) do
      :not_text -> ""
      text -> String.slice(text, 0, @max_query_length)
    end
  end

  @spec max_query_length() :: pos_integer()
  def max_query_length, do: @max_query_length
end
