defmodule OpenSbc.Accounts.Application.SignIn do
  @moduledoc false

  alias OpenSbc.Accounts.Application.{
    AccountRepository,
    PasswordHasher,
    RecordAuthEvent,
    TwoFactorRepository
  }

  alias OpenSbc.Accounts.Domain.{Credentials, PendingSignIn, TotpSetting}

  alias OpenSbc.Protection.Application.{
    CheckAttempts,
    ClearAttempts,
    RecordFailedAttempt,
    VerifyHuman
  }

  @account_bucket "login"
  @address_bucket "login-ip"
  @account_limit 10
  @address_limit 30
  @window_seconds 900

  @type input :: %{identifier: term(), password: term(), human_token: String.t() | nil}

  @spec call(input(), RecordAuthEvent.client(), String.t() | nil) ::
          {:ok, {:signed_in, pos_integer()}}
          | {:ok, {:second_factor_required, PendingSignIn.t()}}
          | {:error, :rate_limited | :human_check_failed | :invalid_credentials}
  def call(input, client, return_to) do
    identifier = Credentials.identifier(input[:identifier])
    password = Credentials.password(input[:password])

    with :ok <- verify_human(input[:human_token], client),
         :ok <- validate(identifier, password) do
      account = find(identifier)
      account_key = account_key(account, identifier)

      with :ok <- limit(account_key, identifier, client),
           {:ok, account} <- authenticate(account, identifier, password, client) do
        ClearAttempts.call(@account_bucket, account_key)
        finish(account, client, return_to)
      else
        {:error, :invalid_credentials} ->
          RecordFailedAttempt.call(@account_bucket, account_key, @account_limit, @window_seconds)
          RecordFailedAttempt.call(@address_bucket, client.ip, @address_limit, @window_seconds)
          {:error, :invalid_credentials}

        {:error, reason} ->
          {:error, reason}
      end
    end
  end

  defp verify_human(token, client) do
    case VerifyHuman.call(token, client.ip) do
      :ok -> :ok
      {:error, _reason} -> {:error, :human_check_failed}
    end
  end

  defp validate(identifier, password) do
    if Credentials.usable_identifier?(identifier) and Credentials.usable_password?(password),
      do: :ok,
      else: {:error, :invalid_credentials}
  end

  defp account_key({:ok, account}, _identifier), do: "user:#{account.id}"

  defp account_key({:error, :not_found}, identifier),
    do: "name:" <> Credentials.rate_limit_key(identifier)

  defp limit(account_key, identifier, client) do
    with :ok <- CheckAttempts.call(@account_bucket, account_key, @account_limit, @window_seconds),
         :ok <- CheckAttempts.call(@address_bucket, client.ip, @address_limit, @window_seconds) do
      :ok
    else
      {:error, :rate_limited} ->
        RecordAuthEvent.call("login", :failure, client,
          reason: "rate-limited",
          username: typed_username(identifier)
        )

        {:error, :rate_limited}
    end
  end

  defp authenticate({:ok, account}, _identifier, password, client) do
    if PasswordHasher.impl().verify(password, account.password_hash) do
      {:ok, account}
    else
      RecordAuthEvent.call("login", :failure, client,
        reason: "bad-password",
        user_id: account.id,
        username: account.username
      )

      {:error, :invalid_credentials}
    end
  end

  defp authenticate({:error, :not_found}, identifier, _password, client) do
    PasswordHasher.impl().simulate_verify()

    RecordAuthEvent.call("login", :failure, client,
      reason: "unknown-user",
      username: typed_username(identifier)
    )

    {:error, :invalid_credentials}
  end

  defp typed_username(identifier) do
    if Credentials.email_identifier?(identifier), do: nil, else: identifier
  end

  defp find(identifier) do
    if Credentials.email_identifier?(identifier),
      do: AccountRepository.impl().find_by_email(Credentials.email(identifier)),
      else: AccountRepository.impl().find_by_username(identifier)
  end

  defp finish(account, client, return_to) do
    case TwoFactorRepository.impl().fetch_totp(account.id) do
      {:ok, %TotpSetting{confirmed: true}} ->
        RecordAuthEvent.call("login-password", :success, client,
          reason: "second-factor-required",
          user_id: account.id,
          username: account.username
        )

        pending =
          PendingSignIn.new(account.id, account.username, return_to, System.system_time(:second))

        {:ok, {:second_factor_required, pending}}

      _not_enabled ->
        RecordAuthEvent.call("login", :success, client,
          user_id: account.id,
          username: account.username
        )

        {:ok, {:signed_in, account.id}}
    end
  end
end
