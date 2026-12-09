defmodule OpenSbc.Directory.Domain.Admin.SandboxFilters do
  @moduledoc false

  alias OpenSbc.Directory.Domain.Admin.ListingFields
  alias OpenSbc.Input.Domain.Text
  alias OpenSbc.Site.Domain.Admin.Input

  @statuses ["all", "online", "development", "offline"]
  @max_query 100

  @enforce_keys [:query, :status, :access, :notice]
  defstruct [:query, :status, :access, :notice]

  @type t :: %__MODULE__{
          query: String.t(),
          status: String.t(),
          access: String.t(),
          notice: String.t()
        }

  @spec status_options() :: [{String.t(), String.t()}]
  def status_options do
    [
      {"Any website status", "all"},
      {"Online", "online"},
      {"In development", "development"},
      {"Offline", "offline"}
    ]
  end

  @spec access_options() :: [{String.t(), String.t()}]
  def access_options do
    [{"Any access stage", "all"} | Enum.map(ListingFields.access_stages(), &{&1, &1})]
  end

  @spec notice_options() :: [{String.t(), String.t()}]
  def notice_options do
    [{"Any notice", "all"} | ListingFields.notice_options()]
  end

  @spec from_params(map()) :: t()
  def from_params(params) when is_map(params) do
    %__MODULE__{
      query: params |> Map.get("q") |> Text.line() |> String.slice(0, @max_query),
      status: Input.choice(Map.get(params, "status"), @statuses, "all"),
      access:
        Input.choice(Map.get(params, "access"), ["all" | ListingFields.access_stages()], "all"),
      notice: Input.choice(Map.get(params, "notice"), ["all" | ListingFields.notices()], "all")
    }
  end

  @spec to_params(t()) :: %{optional(String.t()) => String.t()}
  def to_params(%__MODULE__{} = filters) do
    [
      {"q", filters.query, ""},
      {"status", filters.status, "all"},
      {"access", filters.access, "all"},
      {"notice", filters.notice, "all"}
    ]
    |> Enum.reject(fn {_key, value, default} -> value == default end)
    |> Map.new(fn {key, value, _default} -> {key, value} end)
  end
end
