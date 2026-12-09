defmodule OpenSbc.Reviews.Application.ShowReviewEmbed do
  @moduledoc false

  alias OpenSbc.Reviews.Application.ReviewReader
  alias OpenSbc.Reviews.Domain.{RecordId, ReviewEmbed}

  @spec call(term(), map()) ::
          {:ok, %{embed: ReviewEmbed.t(), palette: ReviewEmbed.palette()}} | {:error, :not_found}
  def call(sandbox_id, params) when is_map(params) do
    with {:ok, id} <- RecordId.parse(sandbox_id),
         {:ok, embed} <-
           ReviewReader.impl().embed(id, ReviewEmbed.limit(Map.get(params, "limit"))) do
      {:ok, %{embed: embed, palette: ReviewEmbed.palette(Map.get(params, "theme"))}}
    end
  end
end
