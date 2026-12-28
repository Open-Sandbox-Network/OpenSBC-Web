defmodule OpenSbc.Advertising.Domain.HouseAdInput do
  @moduledoc false

  alias OpenSbc.Community.Domain.TextInput
  alias OpenSbc.Input.Domain.InternalPath

  def parse(params) when is_map(params) do
    with {:ok, fields} <-
           TextInput.gather(
             title: TextInput.required_line(params["title"], :title, "a title", 200),
             path: path(params["path"]),
             surface: surface(params["surface"]),
             position: position(params["position"])
           ) do
      {:ok, Map.put(fields, :active, params["active"] in ["true", "1", "on"])}
    end
  end

  def parse(_params), do: {:error, {:invalid, [base: "Enter promotion details."]}}

  defp path(value) do
    if InternalPath.valid?(value),
      do: {:ok, value},
      else: {:error, {:path, "Enter a valid local link path."}}
  end

  defp surface(value) when value in ["home", "jobs"], do: {:ok, value}
  defp surface(_value), do: {:error, {:surface, "Choose an available placement."}}

  defp position(value) when is_binary(value) and byte_size(value) <= 3 do
    case Integer.parse(value) do
      {number, ""} when number in 0..999 -> {:ok, number}
      _error -> {:error, {:position, "Enter a position from 0 to 999."}}
    end
  end

  defp position(_value), do: {:error, {:position, "Enter a position from 0 to 999."}}
end
