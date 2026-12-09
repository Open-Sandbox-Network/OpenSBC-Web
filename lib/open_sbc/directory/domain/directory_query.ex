defmodule OpenSbc.Directory.Domain.DirectoryQuery do
  @moduledoc false

  alias OpenSbc.Input.Domain.Text

  @page_size 24
  @max_page 40
  @max_text_length 100
  @max_technologies 10
  @default_sort "reviews"

  @dimensions %{"3d" => "3D", "2d" => "2D"}
  @statuses ["online", "development", "offline", "shut-down"]
  @platforms ["windows", "macos", "linux", "browser", "android"]
  @access_stages %{
    "open" => "Open",
    "beta" => "Beta",
    "alpha" => "Alpha",
    "closed-sign-ups" => "Closed sign-ups"
  }
  @sorts ["reviews", "rating", "name", "newest"]

  defstruct text: "",
            dimension: nil,
            status: nil,
            platform: nil,
            access: nil,
            technologies: [],
            sort: @default_sort,
            page: 1

  @type t :: %__MODULE__{
          text: String.t(),
          dimension: String.t() | nil,
          status: String.t() | nil,
          platform: String.t() | nil,
          access: String.t() | nil,
          technologies: [String.t()],
          sort: String.t(),
          page: pos_integer()
        }

  @spec from_params(map()) :: t()
  def from_params(params) when is_map(params) do
    %__MODULE__{
      text: text(Map.get(params, "q")),
      dimension: choice(Map.get(params, "dimension"), Map.keys(@dimensions)),
      status: choice(Map.get(params, "status"), @statuses),
      platform: choice(Map.get(params, "platform"), @platforms),
      access: choice(Map.get(params, "access"), Map.keys(@access_stages)),
      technologies: technologies(Map.get(params, "tech")),
      sort: choice(Map.get(params, "sort"), @sorts) || @default_sort,
      page: page(Map.get(params, "page"))
    }
  end

  @spec to_params(t()) :: [{String.t(), String.t()}]
  def to_params(%__MODULE__{} = query) do
    [
      {"q", if(query.text != "", do: query.text)},
      {"dimension", query.dimension},
      {"status", query.status},
      {"platform", query.platform},
      {"access", query.access}
    ]
    |> Enum.concat(Enum.map(query.technologies, &{"tech[]", &1}))
    |> Enum.concat([
      {"sort", if(query.sort != @default_sort, do: query.sort)},
      {"page", if(query.page > 1, do: Integer.to_string(query.page))}
    ])
    |> Enum.reject(fn {_key, value} -> is_nil(value) end)
  end

  @spec filtered?(t()) :: boolean()
  def filtered?(%__MODULE__{} = query) do
    query.text != "" or query.technologies != [] or
      Enum.any?([query.dimension, query.status, query.platform, query.access], &(&1 != nil))
  end

  @spec limit(t()) :: pos_integer()
  def limit(%__MODULE__{page: page}), do: page * @page_size

  @spec more?(t(), non_neg_integer()) :: boolean()
  def more?(%__MODULE__{page: page} = query, total), do: page < @max_page and total > limit(query)

  @spec next_page(t()) :: t()
  def next_page(%__MODULE__{page: page} = query), do: %{query | page: min(page + 1, @max_page)}

  @spec first_page(t()) :: t()
  def first_page(%__MODULE__{} = query), do: %{query | page: 1}

  @spec stored_dimension(String.t()) :: String.t()
  def stored_dimension(key), do: Map.fetch!(@dimensions, key)

  @spec stored_access_stage(String.t()) :: String.t()
  def stored_access_stage(key), do: Map.fetch!(@access_stages, key)

  defp text(value), do: value |> Text.line() |> String.slice(0, @max_text_length)

  defp choice(value, allowed) when is_binary(value) do
    normalised = value |> String.trim() |> String.downcase()
    if normalised in allowed, do: normalised
  end

  defp choice(_value, _allowed), do: nil

  defp technologies(values) when is_list(values) do
    values
    |> Enum.filter(&is_binary/1)
    |> Enum.map(&(&1 |> String.trim() |> String.downcase()))
    |> Enum.filter(&String.match?(&1, ~r/^[a-z0-9][a-z0-9-]{0,79}$/))
    |> Enum.uniq()
    |> Enum.take(@max_technologies)
  end

  defp technologies(value) when is_binary(value), do: technologies([value])
  defp technologies(_value), do: []

  defp page(value) when is_binary(value) and byte_size(value) <= 6 do
    case Integer.parse(value) do
      {number, ""} when number >= 1 -> min(number, @max_page)
      _other -> 1
    end
  end

  defp page(value) when is_integer(value) and value >= 1, do: min(value, @max_page)
  defp page(_value), do: 1
end
