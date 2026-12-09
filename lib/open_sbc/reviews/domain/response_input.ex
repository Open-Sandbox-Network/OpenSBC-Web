defmodule OpenSbc.Reviews.Domain.ResponseInput do
  @moduledoc false

  alias OpenSbc.Reviews.Domain.TextField

  @spec validate(term()) :: {:ok, String.t()} | {:error, {:invalid, [{:body, String.t()}]}}
  def validate(text) do
    case TextField.check(text, :text, "your response", required: true, max: 3000) do
      {:ok, body} -> {:ok, body}
      {:error, message} -> {:error, {:invalid, [body: message]}}
    end
  end
end
