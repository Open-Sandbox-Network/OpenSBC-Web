defmodule OpenSbc.Accounts.Infrastructure.EctoSessionRevoker do
  @moduledoc false

  @behaviour OpenSbc.Accounts.Application.SessionRevoker

  import Ecto.Query

  alias OpenSbc.Accounts.Infrastructure.UserTokenRecord
  alias OpenSbc.Repo

  @impl true
  def revoke_other_sessions(user_id, keep_token) do
    sessions = from t in UserTokenRecord, where: t.user_id == ^user_id and t.context == "session"

    others =
      if is_binary(keep_token),
        do: where(sessions, [t], t.token_hash != ^digest(keep_token)),
        else: sessions

    Repo.delete_all(others)
    :ok
  end

  defp digest(token), do: :crypto.hash(:sha256, token) |> Base.encode16(case: :lower)
end
