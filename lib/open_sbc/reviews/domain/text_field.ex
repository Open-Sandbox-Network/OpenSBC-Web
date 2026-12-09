defmodule OpenSbc.Reviews.Domain.TextField do
  @moduledoc false

  alias OpenSbc.Input.Domain.Text

  @type kind :: :line | :text

  @spec clean(term(), kind()) :: String.t()
  def clean(value, :line), do: Text.line(value)
  def clean(value, :text), do: Text.text(value)

  @spec check(term(), kind(), String.t(), keyword()) ::
          {:ok, String.t() | nil} | {:error, String.t()}
  def check(value, kind, label, rules) do
    cleaned = clean(value, kind)
    length = Text.code_points(cleaned)
    minimum = Keyword.get(rules, :min, 0)
    maximum = Keyword.fetch!(rules, :max)

    cond do
      cleaned == "" and Keyword.get(rules, :required, false) ->
        {:error, "Enter #{label}."}

      cleaned == "" ->
        {:ok, nil}

      length < minimum ->
        {:error, "Use #{Text.grouped(minimum)} characters or more for #{label}."}

      length > maximum ->
        {:error, "Use #{Text.grouped(maximum)} characters or fewer for #{label}."}

      true ->
        {:ok, cleaned}
    end
  end
end
