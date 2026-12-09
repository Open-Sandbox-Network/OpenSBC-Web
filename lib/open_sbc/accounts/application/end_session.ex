defmodule OpenSbc.Accounts.Application.EndSession do
  @moduledoc false

  alias OpenSbc.Accounts.Application.SessionStore

  @spec call(binary() | nil) :: :ok
  def call(token) when is_binary(token), do: SessionStore.impl().delete_session(token)
  def call(_token), do: :ok
end
