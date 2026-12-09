defmodule OpenSbc.Accounts.Application.IdentifySession do
  @moduledoc false

  alias OpenSbc.Accounts.Application.SessionStore

  @spec call(binary() | nil) :: {:ok, OpenSbc.Accounts.Domain.Viewer.t()} | {:error, :not_found}
  def call(token) when is_binary(token), do: SessionStore.impl().fetch_viewer(token)
  def call(_token), do: {:error, :not_found}
end
