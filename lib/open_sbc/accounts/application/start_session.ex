defmodule OpenSbc.Accounts.Application.StartSession do
  @moduledoc false

  alias OpenSbc.Accounts.Application.SessionStore

  @session_lifetime_seconds 60 * 60 * 24 * 60

  def session_lifetime_seconds, do: @session_lifetime_seconds

  @spec call(pos_integer()) :: {:ok, binary()} | {:error, term()}
  def call(user_id), do: SessionStore.impl().create_session(user_id, @session_lifetime_seconds)
end
