defmodule OpenSbc.Reviews.Application.Admin.AdminReviewRepository do
  @moduledoc false

  @type row :: %{
          id: pos_integer(),
          title: String.t() | nil,
          rating: integer(),
          featured: boolean(),
          written_at: DateTime.t(),
          author: String.t(),
          sandbox: %{id: pos_integer(), slug: String.t(), name: String.t()}
        }

  @callback written(offset :: non_neg_integer(), limit :: pos_integer()) :: [row()]
  @callback set_featured(id :: pos_integer(), featured :: boolean()) :: :ok | {:error, :not_found}
  @callback remove(id :: pos_integer()) :: :ok | {:error, :not_found}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
