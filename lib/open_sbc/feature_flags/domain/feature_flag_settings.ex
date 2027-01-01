defmodule OpenSbc.FeatureFlags.Domain.FeatureFlagSettings do
  @moduledoc false

  @key_pattern ~r/\A[a-z][a-z0-9_]{0,63}\z/
  @datetime_fields [:starts_at, :ends_at, :trial_until, :required_at]

  def parse(key, params) when is_binary(key) and is_map(params) do
    with :ok <- validate_key(key),
         {:ok, enabled} <- parse_enabled(params["enabled"]),
         {:ok, times} <- parse_times(params),
         :ok <- validate_order(times) do
      {:ok, Map.merge(%{key: key, enabled: enabled}, times)}
    end
  end

  def parse(_key, _params), do: {:error, {:invalid, [key: "Enter a valid feature key."]}}

  defp validate_key(key) do
    if Regex.match?(@key_pattern, key),
      do: :ok,
      else: {:error, {:invalid, [key: "Use lowercase letters, numbers, and underscores."]}}
  end

  defp parse_enabled(value), do: {:ok, value in ["true", "1", "on"]}

  defp parse_times(params) do
    Enum.reduce_while(@datetime_fields, {:ok, %{}}, fn field, {:ok, acc} ->
      case parse_time(params[Atom.to_string(field)]) do
        {:ok, datetime} ->
          {:cont, {:ok, Map.put(acc, field, datetime)}}

        :error ->
          {:halt,
           {:error, {:invalid, [{field, "Enter a valid ISO-8601 timestamp or leave it blank."}]}}}
      end
    end)
  end

  defp parse_time(value) when value in [nil, ""], do: {:ok, nil}

  defp parse_time(value) when is_binary(value) do
    case DateTime.from_iso8601(value) do
      {:ok, datetime, _offset} ->
        {:ok, datetime |> DateTime.to_unix(:second) |> DateTime.from_unix!()}

      _error ->
        :error
    end
  end

  defp parse_time(_value), do: :error

  defp validate_order(%{starts_at: nil}), do: :ok

  defp validate_order(%{starts_at: %DateTime{} = starts_at} = times) do
    bad_order? =
      Enum.any?([:ends_at, :trial_until, :required_at], fn field ->
        case Map.get(times, field) do
          %DateTime{} = time -> DateTime.compare(time, starts_at) == :lt
          nil -> false
        end
      end)

    if bad_order?,
      do:
        {:error,
         {:invalid,
          [starts_at: "The start must not be later than an end, trial, or required date."]}},
      else: :ok
  end
end
