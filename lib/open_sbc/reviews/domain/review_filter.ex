defmodule OpenSbc.Reviews.Domain.ReviewFilter do
  @moduledoc false

  alias OpenSbc.Reviews.Domain.TextField

  @sorts %{
    "helpful" => :helpful,
    "newest" => :newest,
    "oldest" => :oldest,
    "highest" => :highest,
    "lowest" => :lowest
  }

  @query_max_length 100
  @max_page 10_000

  defstruct query: nil, stars: nil, sort: :helpful, page: 1

  @type sort :: :helpful | :newest | :oldest | :highest | :lowest

  @type t :: %__MODULE__{
          query: String.t() | nil,
          stars: 1..5 | nil,
          sort: sort(),
          page: pos_integer()
        }

  @spec from_params(map()) :: t()
  def from_params(params) when is_map(params) do
    %__MODULE__{
      query: query(Map.get(params, "q")),
      stars: stars(Map.get(params, "stars")),
      sort: Map.get(@sorts, Map.get(params, "sort"), :helpful),
      page: page(Map.get(params, "page"))
    }
  end

  @spec filtered?(t()) :: boolean()
  def filtered?(%__MODULE__{query: nil, stars: nil}), do: false
  def filtered?(%__MODULE__{}), do: true

  @spec to_params(t()) :: %{optional(String.t()) => String.t()}
  def to_params(%__MODULE__{} = filter) do
    [
      {"q", filter.query},
      {"stars", filter.stars && Integer.to_string(filter.stars)},
      {"sort", filter.sort != :helpful && Atom.to_string(filter.sort)}
    ]
    |> Enum.filter(fn {_key, value} -> is_binary(value) end)
    |> Map.new()
  end

  @spec to_params_with_page(t()) :: %{optional(String.t()) => String.t()}
  def to_params_with_page(%__MODULE__{page: 1} = filter), do: to_params(filter)

  def to_params_with_page(%__MODULE__{page: page} = filter),
    do: Map.put(to_params(filter), "page", Integer.to_string(page))

  defp query(value) when is_binary(value) do
    case TextField.clean(value, :line) do
      "" -> nil
      cleaned -> String.slice(cleaned, 0, @query_max_length)
    end
  end

  defp query(_value), do: nil

  defp stars(value) when value in ["1", "2", "3", "4", "5"], do: String.to_integer(value)
  defp stars(_value), do: nil

  defp page(value) when is_binary(value) and byte_size(value) <= 6 do
    case Integer.parse(value) do
      {page, ""} when page >= 1 and page <= @max_page -> page
      _ -> 1
    end
  end

  defp page(_value), do: 1
end
