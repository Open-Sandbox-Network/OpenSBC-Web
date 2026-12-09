defmodule OpenSbc.Directory.Application.Listings.ShutdownRepository do
  @moduledoc false

  @callback mark_shut_down(pos_integer(), Date.t(), record_id :: pos_integer()) :: :ok
  @callback mark_reopened(pos_integer()) :: :ok

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
