defmodule OpenSbc.Accounts.Application.RegisterAccount do
  @moduledoc false

  alias OpenSbc.Accounts.Application.{
    AccountRepository,
    PasswordHasher,
    RecordAuthEvent,
    SendEmailConfirmation
  }

  alias OpenSbc.Accounts.Domain.Credentials
  alias OpenSbc.Protection.Application.{CheckRate, VerifyHuman}

  @limit 5
  @window_seconds 3600
  @email_unavailable "That address cannot be used. Try another."

  @type input :: %{
          username: term(),
          email: term(),
          password: term(),
          human_token: String.t() | nil
        }

  @spec call(input(), RecordAuthEvent.client(), (String.t() -> String.t())) ::
          {:ok, %{user_id: pos_integer(), email_sent: boolean()}}
          | {:error, :rate_limited | :human_check_failed | {:invalid, [{atom(), String.t()}]}}
  def call(input, client, link_for) do
    username = Credentials.username(input[:username])
    email = Credentials.email(input[:email])
    password = Credentials.password(input[:password])

    with :ok <- limit(username, client),
         :ok <- verify_human(input[:human_token], client),
         :ok <- validate(username, email, password),
         :ok <- ensure_email_available(email),
         {:ok, account} <- create(username, email, password, client) do
      RecordAuthEvent.call("signup", :success, client,
        user_id: account.id,
        username: account.username
      )

      email_sent = SendEmailConfirmation.call(account.id, email, link_for) == :ok
      {:ok, %{user_id: account.id, email_sent: email_sent}}
    end
  end

  defp limit(username, client) do
    case CheckRate.call("signup-ip", client.ip, @limit, @window_seconds) do
      :ok ->
        :ok

      {:error, :rate_limited} ->
        RecordAuthEvent.call("signup", :failure, client,
          reason: "rate-limited",
          username: username
        )

        {:error, :rate_limited}
    end
  end

  defp verify_human(token, client) do
    case VerifyHuman.call(token, client.ip) do
      :ok -> :ok
      {:error, _reason} -> {:error, :human_check_failed}
    end
  end

  defp validate(username, email, password) do
    errors =
      [
        username: Credentials.username_problem(username),
        email: Credentials.email_problem(email),
        password: Credentials.password_problem(password)
      ]
      |> Enum.reject(fn {_field, problem} -> is_nil(problem) end)

    if errors == [], do: :ok, else: {:error, {:invalid, errors}}
  end

  defp ensure_email_available(email) do
    if AccountRepository.impl().email_taken?(email, nil),
      do: {:error, {:invalid, [email: @email_unavailable]}},
      else: :ok
  end

  defp create(username, email, password, client) do
    new_account = %{
      username: username,
      email: email,
      password_hash: PasswordHasher.impl().hash(password)
    }

    case AccountRepository.impl().create(new_account) do
      {:ok, account} ->
        {:ok, account}

      {:error, :username_taken} ->
        RecordAuthEvent.call("signup", :failure, client,
          reason: "duplicate-username",
          username: username
        )

        {:error, {:invalid, [username: "That username is already taken. Try another."]}}

      {:error, :email_taken} ->
        {:error, {:invalid, [email: @email_unavailable]}}
    end
  end
end
