defmodule OpenSbc.Accounts.Infrastructure.EctoAccountRepository do
  @moduledoc false

  @behaviour OpenSbc.Accounts.Application.AccountRepository

  import Ecto.Query

  alias Ecto.Changeset
  alias OpenSbc.Accounts.Domain.{Account, Viewer}
  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Repo

  @impl true
  def get(user_id) do
    case Repo.get(UserRecord, user_id) do
      nil -> {:error, :not_found}
      user -> {:ok, to_account(user)}
    end
  end

  @impl true
  def find_by_username(username), do: one(from u in UserRecord, where: u.username == ^username)

  @impl true
  def find_by_email(email), do: one(from u in UserRecord, where: u.email == ^email)

  @impl true
  def email_taken?(email, except_user_id) do
    query = from u in UserRecord, where: u.email == ^email and not is_nil(u.email_verified_at)

    query =
      if except_user_id, do: where(query, [u], u.id != ^except_user_id), else: query

    Repo.exists?(query)
  end

  @impl true
  def create(new_account) do
    Repo.transact(fn ->
      release_unconfirmed_email(new_account.email)

      %UserRecord{}
      |> Changeset.change(
        username: new_account.username,
        email: new_account.email,
        password_hash: new_account.password_hash,
        role: "user"
      )
      |> Changeset.unique_constraint(:username)
      |> Changeset.unique_constraint(:email)
      |> Repo.insert()
      |> case do
        {:ok, user} -> {:ok, to_account(user)}
        {:error, changeset} -> {:error, conflict(changeset)}
      end
    end)
  end

  @impl true
  def update_password(user_id, password_hash) do
    Repo.update_all(from(u in UserRecord, where: u.id == ^user_id),
      set: [password_hash: password_hash, updated_at: now()]
    )

    :ok
  end

  @impl true
  def delete(user_id) do
    Repo.delete_all(from u in UserRecord, where: u.id == ^user_id)
    :ok
  end

  defp release_unconfirmed_email(email) do
    Repo.update_all(
      from(u in UserRecord, where: u.email == ^email and is_nil(u.email_verified_at)),
      set: [email: nil, updated_at: now()]
    )
  end

  defp conflict(%Changeset{errors: errors}) do
    if Keyword.has_key?(errors, :username), do: :username_taken, else: :email_taken
  end

  defp one(query) do
    case Repo.one(query) do
      nil -> {:error, :not_found}
      user -> {:ok, to_account(user)}
    end
  end

  defp to_account(%UserRecord{} = user) do
    %Account{
      id: user.id,
      username: user.username,
      password_hash: user.password_hash,
      role: Viewer.role_from_string(user.role),
      display_name: user.display_name,
      email: user.email,
      email_verified_at: user.email_verified_at
    }
  end

  defp now, do: DateTime.utc_now() |> DateTime.truncate(:second)
end
