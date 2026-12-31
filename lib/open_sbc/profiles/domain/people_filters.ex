defmodule OpenSbc.Profiles.Domain.PeopleFilters do
  @moduledoc false

  alias OpenSbc.Profiles.Domain.Person
  alias OpenSbc.Site.Domain.Admin.Input

  @initiatives ["all", "yes", "no"]
  @sorts ["name_asc", "name_desc", "newest", "oldest", "most_vouches"]

  @enforce_keys [:query, :initiative, :sort]
  defstruct [:query, :initiative, :sort]

  @type t :: %__MODULE__{
          query: String.t(),
          initiative: String.t(),
          sort: String.t()
        }

  @spec initiative_options() :: [{String.t(), String.t()}]
  def initiative_options do
    [
      {"Anyone", "all"},
      {"Initiative members", "yes"},
      {"Non-members", "no"}
    ]
  end

  @spec sort_options() :: [{String.t(), String.t()}]
  def sort_options do
    [
      {"Name A–Z", "name_asc"},
      {"Name Z–A", "name_desc"},
      {"Newest members", "newest"},
      {"Oldest members", "oldest"},
      {"Most vouches", "most_vouches"}
    ]
  end

  @spec from_params(map()) :: t()
  def from_params(params) when is_map(params) do
    %__MODULE__{
      query: Person.search_query(Map.get(params, "q")),
      initiative: Input.choice(Map.get(params, "initiative"), @initiatives, "all"),
      sort: Input.choice(Map.get(params, "sort"), @sorts, "name_asc")
    }
  end

  @spec to_params(t()) :: %{optional(String.t()) => String.t()}
  def to_params(%__MODULE__{} = filters) do
    [
      {"q", filters.query, ""},
      {"initiative", filters.initiative, "all"},
      {"sort", filters.sort, "name_asc"}
    ]
    |> Enum.reject(fn {_key, value, default} -> value == default end)
    |> Map.new(fn {key, value, _default} -> {key, value} end)
  end
end
