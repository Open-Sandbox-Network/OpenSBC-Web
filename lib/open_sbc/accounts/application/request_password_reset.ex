defmodule OpenSbc.Accounts.Application.RequestPasswordReset do
  @moduledoc false

  alias OpenSbc.Accounts.Application.{AccountRepository, AccountTokenStore, RecordAuthEvent}
  alias OpenSbc.Accounts.Domain.{Account, Credentials, LinkToken}
  alias OpenSbc.Mail.Application.SendMessage
  alias OpenSbc.Mail.Domain.Message
  alias OpenSbc.Protection.Application.{CheckRate, VerifyHuman}

  @limit 5
  @window_seconds 3600
  @lifetime_minutes 30

  @type input :: %{email: term(), human_token: String.t() | nil}

  @spec call(input(), RecordAuthEvent.client(), (String.t() -> String.t())) ::
          :ok | {:error, :rate_limited | :human_check_failed}
  def call(input, client, link_for) do
    email = Credentials.email(input[:email])

    with :ok <- CheckRate.call("reset-request", rate_key(email, client), @limit, @window_seconds),
         :ok <- verify_human(input[:human_token], client) do
      deliver(email, client, link_for)
    end
  end

  defp rate_key("", client), do: client.ip
  defp rate_key(email, _client), do: String.slice(email, 0, 190)

  defp verify_human(token, client) do
    case VerifyHuman.call(token, client.ip) do
      :ok -> :ok
      {:error, _reason} -> {:error, :human_check_failed}
    end
  end

  defp deliver(email, client, link_for) do
    case recoverable_account(email) do
      {:ok, account} ->
        send_link(account, email, link_for)

        RecordAuthEvent.call("password-reset-request", :success, client,
          reason: "sent",
          user_id: account.id,
          username: account.username
        )

      :none ->
        RecordAuthEvent.call("password-reset-request", :success, client, reason: "no-account")
    end
  end

  defp recoverable_account(email) do
    with nil <- Credentials.email_problem(email),
         {:ok, account} <- AccountRepository.impl().find_by_email(email),
         true <- Account.email_verified?(account) do
      {:ok, account}
    else
      _unrecoverable -> :none
    end
  end

  defp send_link(account, email, link_for) do
    token = LinkToken.from_bytes(:crypto.strong_rand_bytes(LinkToken.random_bytes_needed()))

    expires_at =
      DateTime.utc_now() |> DateTime.add(@lifetime_minutes * 60) |> DateTime.truncate(:second)

    :ok =
      AccountTokenStore.impl().issue(
        :password_reset,
        account.id,
        email,
        LinkToken.digest(token),
        expires_at
      )

    SendMessage.call(%Message{
      to: email,
      subject: "Reset your OpenSBC password",
      text: """
      Use this link to choose a new password:

      #{link_for.(token)}

      The link works once, for #{@lifetime_minutes} minutes. If you did not ask for this, you can ignore this message. Your password has not changed.
      """
    })
  end
end
