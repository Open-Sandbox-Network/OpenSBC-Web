defmodule OpenSbc.Reviews.Domain.ReviewText do
  @moduledoc false

  @spec points(String.t() | nil) :: [String.t()]
  def points(nil), do: []

  def points(text) when is_binary(text) do
    text
    |> String.split("\n")
    |> Enum.map(&(&1 |> String.trim() |> strip_marker()))
    |> Enum.reject(&(&1 == ""))
  end

  defp strip_marker("- " <> rest), do: String.trim_leading(rest)
  defp strip_marker("* " <> rest), do: String.trim_leading(rest)
  defp strip_marker(line), do: line
end
