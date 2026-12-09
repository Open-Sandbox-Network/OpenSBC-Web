defmodule OpenSbc.Profiles.Domain.FormText do
  @moduledoc false

  alias OpenSbc.Input.Domain.Text

  @type kind :: :line | :text

  @spec clean(term(), kind()) :: String.t() | :not_text
  def clean(nil, _kind), do: ""
  def clean(value, :line) when is_binary(value), do: Text.line(value)
  def clean(value, :text) when is_binary(value), do: Text.text(value)
  def clean(_value, _kind), do: :not_text

  @spec check(term(), kind(), keyword()) :: {:ok, String.t()} | {:error, String.t()}
  def check(value, kind, rules) do
    label = Keyword.fetch!(rules, :label)
    max = Keyword.fetch!(rules, :max)
    required = Keyword.get(rules, :required, false)

    case clean(value, kind) do
      :not_text -> {:error, "Enter text for #{label}."}
      "" when required -> {:error, "Enter #{label}."}
      "" -> {:ok, ""}
      text -> within_limit(text, max, label)
    end
  end

  @spec blank_to_nil(String.t()) :: String.t() | nil
  defdelegate blank_to_nil(text), to: Text

  @spec code_points(String.t()) :: non_neg_integer()
  defdelegate code_points(text), to: Text

  defp within_limit(text, max, label) do
    if Text.too_long?(text, max),
      do: {:error, "Use #{max} characters or fewer for #{label}."},
      else: {:ok, text}
  end
end
