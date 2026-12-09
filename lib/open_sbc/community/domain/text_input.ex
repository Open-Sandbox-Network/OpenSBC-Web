defmodule OpenSbc.Community.Domain.TextInput do
  @moduledoc false

  alias OpenSbc.Input.Domain.Text

  @type field_error :: {atom(), String.t()}
  @type result :: {:ok, term()} | {:error, field_error()}

  @raw_bytes_per_character 8

  @spec clean_line(term()) :: String.t()
  defdelegate clean_line(value), to: Text, as: :line

  @spec clean_text(term()) :: String.t()
  defdelegate clean_text(value), to: Text, as: :text

  @spec required_line(term(), atom(), String.t(), pos_integer()) :: result()
  def required_line(raw, field, label, max),
    do: validate(raw, field, label, max, true, &Text.line/1)

  @spec optional_line(term(), atom(), String.t(), pos_integer()) :: result()
  def optional_line(raw, field, label, max),
    do: validate(raw, field, label, max, false, &Text.line/1)

  @spec required_text(term(), atom(), String.t(), pos_integer()) :: result()
  def required_text(raw, field, label, max),
    do: validate(raw, field, label, max, true, &Text.text/1)

  @spec optional_text(term(), atom(), String.t(), pos_integer()) :: result()
  def optional_text(raw, field, label, max),
    do: validate(raw, field, label, max, false, &Text.text/1)

  @spec gather(keyword(result())) :: {:ok, map()} | {:error, {:invalid, [field_error()]}}
  def gather(results) do
    errors = for {_key, {:error, error}} <- results, do: error

    case errors do
      [] -> {:ok, Map.new(results, fn {key, {:ok, value}} -> {key, value} end)}
      errors -> {:error, {:invalid, errors}}
    end
  end

  defp validate(raw, field, label, max, required?, cleaner) do
    if is_binary(raw) and byte_size(raw) > max * @raw_bytes_per_character do
      {:error, {field, too_long(label, max)}}
    else
      raw |> cleaner.() |> check(field, label, max, required?)
    end
  end

  defp check("", field, label, _max, true), do: {:error, {field, "Enter #{label}."}}
  defp check("", _field, _label, _max, false), do: {:ok, nil}

  defp check(value, field, label, max, _required?) do
    if Text.too_long?(value, max), do: {:error, {field, too_long(label, max)}}, else: {:ok, value}
  end

  defp too_long(label, max), do: "Use #{Text.grouped(max)} characters or fewer for #{label}."
end
