defmodule OpenSbc.Directory.Application.Listings.MarkShutDown do
  @moduledoc false

  alias OpenSbc.Directory.Application.Listings.ShutdownRepository

  @spec call(pos_integer(), Date.t(), pos_integer()) :: :ok
  def call(sandbox_id, %Date{} = on, record_id),
    do: ShutdownRepository.impl().mark_shut_down(sandbox_id, on, record_id)
end
