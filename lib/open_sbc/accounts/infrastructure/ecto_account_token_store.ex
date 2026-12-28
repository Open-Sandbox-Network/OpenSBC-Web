defmodule OpenSbc.Accounts.Infrastructure.EctoAccountTokenStore do
  @moduledoc false

  @behaviour OpenSbc.Accounts.Application.AccountTokenStore

  import Ecto.Query

  alias OpenSbc.Accounts.Infrastructure.{UserRecord, UserTokenRecord}
  alias OpenSbc.Repo

  @contexts %{email_verification: "email_verification", password_reset: "password_reset"}

  @impl true
  def issue(purpose, user_id, sent_to, token_digest, expires_at) do
    Repo.insert!(%UserTokenRecord{
      user_id: user_id,
      context: Map.fetch!(@contexts, purpose),
      sent_to: sent_to,
      token_hash: token_digest,
      expires_at: expires_at
    })

    :ok
  end

  @impl true
  def find_open(purpose, token_digest) do
    case Repo.one(open_token(Map.fetch!(@contexts, purpose), token_digest)) do
      nil -> {:error, :invalid}
      token -> {:ok, %{user_id: token.user_id, sent_to: token.sent_to}}
    end
  end

  @impl true
  def confirm_email(token_digest) do
    Repo.transact(fn ->
      with {:ok, token} <- fetch_open(@contexts.email_verification, token_digest),
           :ok <- ensure_unclaimed(token.sent_to, token.user_id) do
        now = now()
        consume_open_tokens(token.user_id, @contexts.email_verification, now)
        assign_confirmed_email(token.user_id, token.sent_to, now)
        {:ok, token.user_id}
      end
    end)
  end

  @impl true
  def restore_email(user_id, email) do
    Repo.transact(fn ->
      with :ok <- ensure_unclaimed(email, user_id) do
        now = now()
        consume_open_tokens(user_id, @contexts.email_verification, now)
        consume_open_tokens(user_id, @contexts.password_reset, now)
        assign_confirmed_email(user_id, email, now)
        {:ok, user_id}
      end
    end)
  end

  @impl true
  def reset_password(token_digest, password_hash) do
    Repo.transact(fn ->
      with {:ok, token} <- fetch_open(@contexts.password_reset, token_digest) do
        now = now()
        consume_open_tokens(token.user_id, @contexts.password_reset, now)

        Repo.update_all(from(u in UserRecord, where: u.id == ^token.user_id),
          set: [password_hash: password_hash, updated_at: now]
        )

        {:ok, token.user_id}
      end
    end)
  end

  @impl true
  def pending_email(user_id) do
    now = now()

    Repo.one(
      from t in UserTokenRecord,
        where:
          t.user_id == ^user_id and t.context == ^@contexts.email_verification and
            is_nil(t.consumed_at) and t.expires_at > ^now,
        order_by: [desc: t.id],
        limit: 1,
        select: t.sent_to
    )
  end

  defp fetch_open(context, token_digest) do
    case Repo.one(open_token(context, token_digest)) do
      nil -> {:error, :invalid}
      token -> {:ok, token}
    end
  end

  defp open_token(context, token_digest) do
    now = now()

    from t in UserTokenRecord,
      where:
        t.token_hash == ^token_digest and t.context == ^context and is_nil(t.consumed_at) and
          t.expires_at > ^now
  end

  defp ensure_unclaimed(email, user_id) do
    claimed =
      Repo.exists?(
        from u in UserRecord,
          where: u.email == ^email and not is_nil(u.email_verified_at) and u.id != ^user_id
      )

    if claimed, do: {:error, :email_taken}, else: :ok
  end

  defp assign_confirmed_email(user_id, email, now) do
    Repo.update_all(
      from(u in UserRecord,
        where: u.email == ^email and is_nil(u.email_verified_at) and u.id != ^user_id
      ),
      set: [email: nil, updated_at: now]
    )

    Repo.update_all(from(u in UserRecord, where: u.id == ^user_id),
      set: [email: email, email_verified_at: now, updated_at: now]
    )
  end

  defp consume_open_tokens(user_id, context, now) do
    Repo.update_all(
      from(t in UserTokenRecord,
        where: t.user_id == ^user_id and t.context == ^context and is_nil(t.consumed_at)
      ),
      set: [consumed_at: now]
    )
  end

  defp now, do: DateTime.utc_now() |> DateTime.truncate(:second)
end
