defmodule OpenSbc.Records.Application.RecordRepository do
  @moduledoc false

  alias OpenSbc.Records.Domain.Entry

  @type sandbox :: %{id: pos_integer(), slug: String.t(), name: String.t()}
  @type chain_sandbox :: %{
          id: pos_integer(),
          slug: String.t(),
          name: String.t(),
          deleted: boolean()
        }
  @type head :: %{sequence: pos_integer(), hash: String.t()} | nil
  @type filters :: %{
          optional(:kind) => Entry.kind(),
          optional(:sandbox_id) => pos_integer(),
          optional(:q) => String.t(),
          optional(:sort) => String.t(),
          limit: pos_integer(),
          offset: non_neg_integer()
        }

  @callback append(pos_integer(), (sandbox(), head() -> Entry.t())) ::
              {:ok, Entry.t()} | {:error, :not_found}
  @callback list(filters()) :: [Entry.t()]
  @callback get(pos_integer()) :: Entry.t() | nil
  @callback chain(pos_integer()) :: [Entry.t()]
  @callback head(pos_integer()) :: head()
  @callback sandbox_by_slug(String.t()) :: sandbox() | nil
  @callback chain_by_slug(String.t()) :: chain_sandbox() | nil

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
