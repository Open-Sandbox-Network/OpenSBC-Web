defmodule OpenSbc.Accounts.Application.ChangePassword do
  @moduledoc false

  alias OpenSbc.Accounts.Application.{
    AccountRepository,
    CheckCurrentPassword,
    PasswordHasher,
    RecordAuthEvent,
    SessionStore
  }

  alias OpenSbc.Accounts.Domain.{Credentials, Viewer}

  @type input :: %{current_password: term(), new_password: term()}

  @spec call(Viewer.t(), input(), RecordAuthEvent.client()) ::
          :ok | {:error, :rate_limited | :not_found | {:invalid, [{atom(), String.t()}]}}
  def call(%Viewer{} = viewer, input, client) do
    new_password = Credentials.password(input[:new_password])

    with :ok <- validate(new_password),
         {:ok, account} <- check_current(viewer, input[:current_password], client) do
      AccountRepository.impl().update_password(
        account.id,
        PasswordHasher.impl().hash(new_password)
      )

      SessionStore.impl().delete_all_sessions(account.id)

      RecordAuthEvent.call("password-change", :success, client,
        user_id: account.id,
        username: account.username
      )
    end
  end

  defp validate(new_password) do
    case Credentials.password_problem(new_password) do
      nil -> :ok
      problem -> {:error, {:invalid, [new_password: problem]}}
    end
  end

  defp check_current(viewer, password, client) do
    case CheckCurrentPassword.call(viewer.id, password, :current_password) do
      {:error, {:invalid, _errors}} = rejected ->
        RecordAuthEvent.call("password-change", :failure, client,
          reason: "bad-password",
          user_id: viewer.id,
          username: viewer.username
        )

        rejected

      result ->
        result
    end
  end
end
