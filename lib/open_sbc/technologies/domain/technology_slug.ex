defmodule OpenSbc.Technologies.Domain.TechnologySlug do
  @moduledoc false

  @max_length 80
  @fallback "technology"

  @spec from_name(String.t()) :: String.t()
  def from_name(name) when is_binary(name) do
    slug =
      name
      |> String.downcase()
      |> :unicode.characters_to_nfkd_binary()
      |> String.replace("+", "-plus")
      |> String.replace("#", "-sharp")
      |> String.replace(~r/^\./, "dot")
      |> String.replace(".", "-")
      |> String.replace("&", "-and-")
      |> String.replace(~r/[^a-z0-9]+/, "-")
      |> String.replace(~r/^-+|-+$/, "")
      |> String.slice(0, @max_length)

    if slug == "", do: @fallback, else: slug
  end

  @spec max_length() :: pos_integer()
  def max_length, do: @max_length
end
