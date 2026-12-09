defmodule OpenSbc.Reviews.Domain.ReviewInput do
  @moduledoc false

  alias OpenSbc.Reviews.Domain.TextField

  @enforce_keys [:rating, :title, :body]
  defstruct [:rating, :title, :body, :pros, :cons, :personal_experience]

  @type t :: %__MODULE__{
          rating: 1..5,
          title: String.t(),
          body: String.t(),
          pros: String.t() | nil,
          cons: String.t() | nil,
          personal_experience: String.t() | nil
        }

  @rating_message "Choose a rating from 1 to 5 stars."

  @text_fields [
    {:title, :line, "a title", [required: true, min: 3, max: 100]},
    {:body, :text, "your review", [required: true, min: 20, max: 5000]},
    {:pros, :text, "the pros", [max: 2000]},
    {:cons, :text, "the cons", [max: 2000]},
    {:personal_experience, :text, "your experience", [max: 3000]}
  ]

  @spec validate(map()) :: {:ok, t()} | {:error, {:invalid, [{atom(), String.t()}]}}
  def validate(params) when is_map(params) do
    {rating, rating_errors} =
      case parse_rating(Map.get(params, "rating")) do
        {:ok, rating} -> {rating, []}
        :error -> {nil, [{:rating, @rating_message}]}
      end

    {values, errors} =
      Enum.reduce(@text_fields, {%{rating: rating}, rating_errors}, fn
        {field, kind, label, rules}, {values, errors} ->
          case TextField.check(Map.get(params, Atom.to_string(field)), kind, label, rules) do
            {:ok, value} -> {Map.put(values, field, value), errors}
            {:error, message} -> {values, [{field, message} | errors]}
          end
      end)

    case errors do
      [] -> {:ok, struct!(__MODULE__, values)}
      _ -> {:error, {:invalid, Enum.reverse(errors)}}
    end
  end

  defp parse_rating(value) when is_integer(value) and value in 1..5, do: {:ok, value}

  defp parse_rating(value) when is_binary(value) and byte_size(value) <= 8 do
    case Integer.parse(String.trim(value)) do
      {rating, ""} when rating in 1..5 -> {:ok, rating}
      _ -> :error
    end
  end

  defp parse_rating(_value), do: :error
end
