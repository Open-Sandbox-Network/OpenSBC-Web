defmodule OpenSbc.Accounts.Infrastructure.EctoSessionStore do
  @moduledoc false

  @behaviour OpenSbc.Accounts.Application.SessionStore

  import Ecto.Query

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Accounts.Infrastructure.{UserRecord, UserTokenRecord}
  alias OpenSbc.Media.Infrastructure.MediaRecord
  alias OpenSbc.Repo

  @context "session"

  @impl true
  def create_session(user_id, valid_for_seconds) do
    token = :crypto.strong_rand_bytes(32)
    now = DateTime.utc_now() |> DateTime.truncate(:second)

    %UserTokenRecord{
      user_id: user_id,
      token_hash: hash(token),
      context: @context,
      expires_at: DateTime.add(now, valid_for_seconds, :second)
    }
    |> Repo.insert()
    |> case do
      {:ok, _record} -> {:ok, token}
      {:error, changeset} -> {:error, changeset}
    end
  end

  @impl true
  def fetch_viewer(token) do
    now = DateTime.utc_now()

    query =
      from t in UserTokenRecord,
        join: u in UserRecord,
        on: u.id == t.user_id,
        left_join: m in MediaRecord,
        on: m.id == u.avatar_media_id,
        where: t.token_hash == ^hash(token) and t.context == @context and t.expires_at > ^now,
        select: {u, coalesce(m.display_file, m.original_file)}

    case Repo.one(query) do
      {user, avatar_file} -> {:ok, to_viewer(user, avatar_file)}
      nil -> {:error, :not_found}
    end
  end

  @impl true
  def delete_session(token) do
    Repo.delete_all(from t in UserTokenRecord, where: t.token_hash == ^hash(token))
    :ok
  end

  @impl true
  def delete_all_sessions(user_id) do
    Repo.delete_all(
      from t in UserTokenRecord, where: t.user_id == ^user_id and t.context == @context
    )

    :ok
  end

  def to_viewer(%UserRecord{} = user, avatar_file) do
    %Viewer{
      id: user.id,
      username: user.username,
      display_name: user.display_name,
      role: Viewer.role_from_string(user.role),
      avatar_file: avatar_file,
      email: user.email,
      suggestions_banned: user.suggestions_banned,
      listing_limit: user.listing_limit
    }
  end

  defp hash(token), do: :crypto.hash(:sha256, token) |> Base.encode16(case: :lower)
end
