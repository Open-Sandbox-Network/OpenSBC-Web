defmodule OpenSbc.Community.Application.UpdateCommentRepository do
  @moduledoc false

  @type comment :: %{
          id: pos_integer(),
          author_id: pos_integer(),
          content: String.t(),
          inserted_at: DateTime.t(),
          author_username: String.t(),
          author_name: String.t(),
          author_avatar_file: String.t() | nil
        }

  @callback latest(update_id :: pos_integer(), limit :: pos_integer()) :: [comment()]
  @callback fetch(id :: pos_integer()) ::
              {:ok, %{id: pos_integer(), update_id: pos_integer(), author_id: pos_integer()}}
              | {:error, :not_found}
  @callback insert(%{update_id: pos_integer(), author_id: pos_integer(), content: String.t()}) ::
              {:ok, pos_integer()}
  @callback delete(id :: pos_integer()) :: :ok

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
