defmodule OpenSbc.Records.Application.SnapshotRepository do
  @moduledoc false

  @callback save(entry_id :: pos_integer(), map()) :: :ok
  @callback get(entry_id :: pos_integer()) :: map() | nil

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
