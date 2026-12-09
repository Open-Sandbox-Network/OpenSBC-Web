defmodule OpenSbc.Technologies.Domain.FormInput do
  @moduledoc false

  alias OpenSbc.Input.Domain.Text

  @max_integer_digits 15

  @spec clean_line(term()) :: String.t()
  defdelegate clean_line(value), to: Text, as: :line

  @spec read_line(term(), pos_integer()) :: {:ok, String.t()} | {:error, :too_long}
  def read_line(value, max_length) do
    text = Text.line(value)

    if Text.too_long?(text, max_length), do: {:error, :too_long}, else: {:ok, text}
  end

  @spec code_point_count(String.t()) :: non_neg_integer()
  defdelegate code_point_count(text), to: Text, as: :code_points

  @spec positive_integer(term()) :: {:ok, pos_integer()} | :none | :error
  def positive_integer(value) when is_integer(value) and value > 0, do: {:ok, value}
  def positive_integer(nil), do: :none

  def positive_integer(value) when is_binary(value) do
    case String.trim(value) do
      "" -> :none
      text when byte_size(text) > @max_integer_digits -> :error
      text -> parse_positive(text)
    end
  end

  def positive_integer(_value), do: :error

  @spec web_address(term()) :: {:ok, String.t() | nil} | {:error, :invalid}
  def web_address(value) do
    case Text.web_address(value) do
      {:ok, address} -> {:ok, address}
      :error -> if Text.line(value) == "", do: {:ok, nil}, else: {:error, :invalid}
    end
  end

  defp parse_positive(text) do
    case Integer.parse(text) do
      {number, ""} when number > 0 -> {:ok, number}
      _other -> :error
    end
  end
end
