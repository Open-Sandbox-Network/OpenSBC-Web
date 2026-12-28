defmodule OpenSbc.Accounts.Application.Admin.RestoreEmail do
  @moduledoc false

  alias OpenSbc.Accounts.Application.{AccountTokenStore, RecordAuthEvent}
  alias OpenSbc.Accounts.Application.Admin.FetchRestorableAccount
  alias OpenSbc.Accounts.Domain.{Credentials, Viewer}

  @spec call(Viewer.t() | nil, term(), term(), RecordAuthEvent.client()) ::
          {:ok, %{username: String.t(), email: String.t()}}
          | {:error, :forbidden | :not_found | {:invalid, [{:email, String.t()}]}}
  def call(viewer, id, email_input, client) do
    email = Credentials.email(email_input)

    with {:ok, account} <- FetchRestorableAccount.call(viewer, id),
         :ok <- validate(email),
         :ok <- assign(account.id, email) do
      RecordAuthEvent.call("admin-email-restore", :success, client,
        reason: "by #{viewer.username}",
        user_id: account.id,
        username: account.username
      )

      {:ok, %{username: account.username, email: email}}
    end
  end

  defp validate(email) do
    case Credentials.email_problem(email) do
      nil -> :ok
      problem -> {:error, {:invalid, [email: problem]}}
    end
  end

  defp assign(user_id, email) do
    case AccountTokenStore.impl().restore_email(user_id, email) do
      {:ok, _user_id} ->
        :ok

      {:error, :email_taken} ->
        {:error, {:invalid, [email: "Another account already uses that address."]}}
    end
  end
end
