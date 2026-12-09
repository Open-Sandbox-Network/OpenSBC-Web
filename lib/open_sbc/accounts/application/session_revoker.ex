defmodule OpenSbc.Accounts.Application.SessionRevoker do
  @moduledoc false

  @callback revoke_other_sessions(user_id :: pos_integer(), keep_token :: binary() | nil) :: :ok

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
