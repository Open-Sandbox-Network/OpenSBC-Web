defmodule OpenSbc.Records.Domain.RecordQuery do
  @moduledoc false

  alias OpenSbc.Input.Domain.Text
  alias OpenSbc.Records.Domain.Entry

  @max_text_length 100
  @max_page 10_000
  @default_sort "newest"
  @sorts ["newest", "oldest", "sandbox"]

  defstruct text: "",
            kind: nil,
            sort: @default_sort,
            page: 1

  @type t :: %__MODULE__{
          text: String.t(),
          kind: Entry.kind() | nil,
          sort: String.t(),
          page: pos_integer()
        }

  @spec from_params(map()) :: t()
  def from_params(params) when is_map(params) do
    %__MODULE__{
      text: text(Map.get(params, "q")),
      kind: Entry.kind_from_param(Map.get(params, "type")),
      sort: choice(Map.get(params, "sort"), @sorts) || @default_sort,
      page: page(Map.get(params, "page"))
    }
  end

  @spec to_params(t()) :: map()
  def to_params(%__MODULE__{} = query) do
    %{
      "q" => if(query.text != "", do: query.text),
      "type" => query.kind && Atom.to_string(query.kind),
      "sort" => if(query.sort != @default_sort, do: query.sort),
      "page" => if(query.page > 1, do: Integer.to_string(query.page))
    }
    |> Enum.reject(fn {_key, value} -> is_nil(value) end)
    |> Map.new()
  end

  @spec filtered?(t()) :: boolean()
  def filtered?(%__MODULE__{} = query) do
    query.text != "" or query.kind != nil or query.sort != @default_sort
  end

  @spec sort_options() :: [{String.t(), String.t()}]
  def sort_options do
    [
      {"Newest first", "newest"},
      {"Oldest first", "oldest"},
      {"Sandbox name", "sandbox"}
    ]
  end

  @spec kind_options() :: [{String.t(), String.t()}]
  def kind_options do
    Enum.map(Entry.kinds(), &{Entry.label(&1), Atom.to_string(&1)})
  end

  defp text(value), do: value |> Text.line() |> String.slice(0, @max_text_length)

  defp choice(value, allowed) when is_binary(value) do
    normalised = value |> String.trim() |> String.downcase()
    if normalised in allowed, do: normalised
  end

  defp choice(_value, _allowed), do: nil

  defp page(value) when is_binary(value) and byte_size(value) <= 6 do
    case Integer.parse(value) do
      {number, ""} when number >= 1 -> min(number, @max_page)
      _other -> 1
    end
  end

  defp page(value) when is_integer(value) and value >= 1, do: min(value, @max_page)
  defp page(_value), do: 1
end
