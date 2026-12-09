defmodule OpenSbc.Accounts.Application.SessionStore do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer

  @callback create_session(user_id :: pos_integer(), valid_for_seconds :: pos_integer()) ::
              {:ok, token :: binary()} | {:error, term()}
  @callback fetch_viewer(token :: binary()) :: {:ok, Viewer.t()} | {:error, :not_found}
  @callback delete_session(token :: binary()) :: :ok
  @callback delete_all_sessions(user_id :: pos_integer()) :: :ok

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
