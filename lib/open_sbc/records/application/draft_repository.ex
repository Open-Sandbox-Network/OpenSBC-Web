defmodule OpenSbc.Records.Application.DraftRepository do
  @moduledoc false

  alias OpenSbc.Records.Domain.Draft

  @callback save(Draft.t()) :: :ok
  @callback fetch(token_digest :: String.t()) :: Draft.t() | nil
  @callback delete(token_digest :: String.t()) :: :ok

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
