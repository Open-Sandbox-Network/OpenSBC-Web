defmodule OpenSbc.Accounts.Domain.Admin.UserFilters do
  @moduledoc false

  alias OpenSbc.Input.Domain.Text
  alias OpenSbc.Site.Domain.Admin.Input

  @roles ["all", "owner", "admin", "user"]
  @flags ["all", "yes", "no"]
  @sorts [
    "role",
    "username_asc",
    "username_desc",
    "joined_desc",
    "joined_asc",
    "sandboxes_desc",
    "sandboxes_asc"
  ]
  @max_query 80

  @enforce_keys [:query, :role, :initiative_member, :suggestions_banned, :sort]
  defstruct [:query, :role, :initiative_member, :suggestions_banned, :sort]

  @type t :: %__MODULE__{
          query: String.t(),
          role: String.t(),
          initiative_member: String.t(),
          suggestions_banned: String.t(),
          sort: String.t()
        }

  @spec role_options() :: [{String.t(), String.t()}]
  def role_options do
    [
      {"Any role", "all"},
      {"Owner", "owner"},
      {"Administrator", "admin"},
      {"Member", "user"}
    ]
  end

  @spec flag_options(String.t()) :: [{String.t(), String.t()}]
  def flag_options(label) do
    [
      {"Any #{label}", "all"},
      {"Yes", "yes"},
      {"No", "no"}
    ]
  end

  @spec sort_options() :: [{String.t(), String.t()}]
  def sort_options do
    [
      {"Role", "role"},
      {"Username A–Z", "username_asc"},
      {"Username Z–A", "username_desc"},
      {"Newest first", "joined_desc"},
      {"Oldest first", "joined_asc"},
      {"Most sandboxes", "sandboxes_desc"},
      {"Fewest sandboxes", "sandboxes_asc"}
    ]
  end

  @spec from_params(map()) :: t()
  def from_params(params) when is_map(params) do
    %__MODULE__{
      query: params |> Map.get("q") |> Text.line() |> String.slice(0, @max_query),
      role: Input.choice(Map.get(params, "role"), @roles, "all"),
      initiative_member: Input.choice(Map.get(params, "initiative"), @flags, "all"),
      suggestions_banned: Input.choice(Map.get(params, "suggestions"), @flags, "all"),
      sort: Input.choice(Map.get(params, "sort"), @sorts, "role")
    }
  end

  @spec to_params(t()) :: %{optional(String.t()) => String.t()}
  def to_params(%__MODULE__{} = filters) do
    [
      {"q", filters.query, ""},
      {"role", filters.role, "all"},
      {"initiative", filters.initiative_member, "all"},
      {"suggestions", filters.suggestions_banned, "all"},
      {"sort", filters.sort, "role"}
    ]
    |> Enum.reject(fn {_key, value, default} -> value == default end)
    |> Map.new(fn {key, value, _default} -> {key, value} end)
  end
end
