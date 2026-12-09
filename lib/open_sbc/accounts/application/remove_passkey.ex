defmodule OpenSbc.Accounts.Application.RemovePasskey do
  @moduledoc false

  alias OpenSbc.Accounts.Application.{PasskeyRepository, RecordAuthEvent}
  alias OpenSbc.Accounts.Domain.Viewer

  @spec call(Viewer.t(), term(), RecordAuthEvent.client()) :: :ok | {:error, :not_found}
  def call(%Viewer{} = viewer, passkey_id, client) do
    with {:ok, id} <- parse_id(passkey_id),
         :ok <- PasskeyRepository.impl().remove(viewer.id, id) do
      RecordAuthEvent.call("passkey-removed", :success, client,
        user_id: viewer.id,
        username: viewer.username
      )
    end
  end

  defp parse_id(value) when is_binary(value) do
    case Integer.parse(value) do
      {id, ""} when id > 0 -> {:ok, id}
      _invalid -> {:error, :not_found}
    end
  end

  defp parse_id(_value), do: {:error, :not_found}
end
