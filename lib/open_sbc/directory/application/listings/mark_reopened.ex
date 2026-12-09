defmodule OpenSbc.Directory.Application.Listings.MarkReopened do
  @moduledoc false

  alias OpenSbc.Directory.Application.Listings.ShutdownRepository

  @spec call(pos_integer()) :: :ok
  def call(sandbox_id), do: ShutdownRepository.impl().mark_reopened(sandbox_id)
end
