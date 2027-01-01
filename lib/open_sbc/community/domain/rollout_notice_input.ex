defmodule OpenSbc.Community.Domain.RolloutNoticeInput do
  @moduledoc false

  alias OpenSbc.Community.Domain.TextInput

  def parse(params) when is_map(params) do
    with {:ok, fields} <-
           TextInput.gather(
             visible_from: datetime(params["visible_from"], :visible_from),
             visible_until: datetime(params["visible_until"], :visible_until)
           ),
         :ok <- validate_order(fields.visible_from, fields.visible_until) do
      {:ok, Map.put(fields, :enabled, params["enabled"] in ["true", "1", "on"])}
    end
  end

  def parse(_params), do: {:error, {:invalid, [base: "Enter notice details."]}}

  defp datetime(value, field) when is_binary(value) and byte_size(value) <= 64 do
    case DateTime.from_iso8601(String.trim(value)) do
      {:ok, value, _offset} -> {:ok, value |> DateTime.to_unix(:second) |> DateTime.from_unix!()}
      _error -> {:error, {field, "Enter a valid ISO-8601 timestamp with an offset."}}
    end
  end

  defp datetime(_value, field),
    do: {:error, {field, "Enter a valid ISO-8601 timestamp with an offset."}}

  defp validate_order(start_at, end_at) do
    if DateTime.compare(start_at, end_at) == :lt,
      do: :ok,
      else: {:error, {:invalid, [visible_until: "The end must be after the start."]}}
  end
end
