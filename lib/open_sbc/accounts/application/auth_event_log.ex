defmodule OpenSbc.Accounts.Application.AuthEventLog do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.AuthEvent

  @callback record(AuthEvent.t()) :: :ok

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
