defmodule OpenSbc.Search.Infrastructure.FullText do
  @moduledoc false

  @minimum_length 3

  @spec phrase(String.t(), [String.t()]) :: {:indexed, String.t()} | {:scan, String.t()}
  def phrase(text, columns \\ []) do
    trimmed = String.trim(text)

    if String.length(trimmed) >= @minimum_length do
      quoted = ~s(") <> String.replace(trimmed, ~s("), ~s("")) <> ~s(")
      {:indexed, column_filter(columns) <> quoted}
    else
      {:scan, String.downcase(trimmed)}
    end
  end

  defmacro indexed(id_field, index, phrase) when is_binary(index) do
    sql = "? IN (SELECT rowid FROM #{index} WHERE #{index} MATCH ?)"

    quote do
      fragment(unquote(sql), unquote(id_field), unquote(phrase))
    end
  end

  defp column_filter([]), do: ""
  defp column_filter(columns), do: "{" <> Enum.join(columns, " ") <> "} : "
end
