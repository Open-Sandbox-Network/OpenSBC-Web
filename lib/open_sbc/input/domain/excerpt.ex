defmodule OpenSbc.Input.Domain.Excerpt do
  @moduledoc false

  @word_boundary_share 0.6

  @spec from_markdown(String.t() | nil, pos_integer()) :: String.t()
  def from_markdown(nil, _limit), do: ""

  def from_markdown(markdown, limit) when is_binary(markdown),
    do: markdown |> flatten() |> shorten(limit)

  @spec shorten(String.t(), pos_integer()) :: String.t()
  def shorten(text, limit) do
    if String.length(text) <= limit do
      text
    else
      cut = String.slice(text, 0, limit)
      before_last_space = cut |> String.split(" ") |> Enum.drop(-1) |> Enum.join(" ")

      kept =
        if String.length(before_last_space) > limit * @word_boundary_share,
          do: before_last_space,
          else: cut

      String.trim_trailing(kept) <> "…"
    end
  end

  defp flatten(markdown) do
    markdown
    |> String.replace_invalid("")
    |> String.replace(~r/^[ \t]{0,3}(```|~~~)[^\n]*$/mu, " ")
    |> String.replace(~r/!\[([^\]]*)\]\([^)]*\)/u, "\\1")
    |> String.replace(~r/\[([^\]]*)\]\([^)]*\)/u, "\\1")
    |> String.replace(~r/<[^>\n]*>/u, " ")
    |> String.replace(~r/^[ \t]{0,3}([-*_][ \t]*){3,}$/mu, " ")
    |> String.replace(~r/^[ \t]{0,3}([#]{1,6}|>+|[-*+]|\d{1,9}[.)])[ \t]+/mu, "")
    |> String.replace(~r/\*\*|__|~~|`/u, "")
    |> String.replace(~r/(?<=\S)\*|\*(?=\S)/u, "")
    |> String.replace(~r/(?<![\p{L}\p{N}])_(?=\S)|(?<=\S)_(?![\p{L}\p{N}])/u, "")
    |> String.replace(~r/\s+/u, " ")
    |> String.trim()
  end
end
