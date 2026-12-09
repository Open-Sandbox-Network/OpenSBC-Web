defmodule OpenSbc.Accounts.Application.SendEmailConfirmation do
  @moduledoc false

  alias OpenSbc.Accounts.Application.AccountTokenStore
  alias OpenSbc.Accounts.Domain.LinkToken
  alias OpenSbc.Mail.Application.SendMessage
  alias OpenSbc.Mail.Domain.Message

  @lifetime_minutes 60

  @spec call(pos_integer(), String.t(), (String.t() -> String.t())) ::
          :ok | {:error, :delivery_failed}
  def call(user_id, email, link_for) do
    token = LinkToken.from_bytes(:crypto.strong_rand_bytes(LinkToken.random_bytes_needed()))

    expires_at =
      DateTime.utc_now() |> DateTime.add(@lifetime_minutes * 60) |> DateTime.truncate(:second)

    :ok =
      AccountTokenStore.impl().issue(
        :email_verification,
        user_id,
        email,
        LinkToken.digest(token),
        expires_at
      )

    case SendMessage.call(message(email, link_for.(token))) do
      :ok -> :ok
      {:error, _reason} -> {:error, :delivery_failed}
    end
  end

  defp message(email, link) do
    %Message{
      to: email,
      subject: "Confirm your email address for OpenSBC",
      text: """
      Confirm this address to finish adding it to your OpenSBC account:

      #{link}

      The link works for #{@lifetime_minutes} minutes. If you did not ask for this, you can ignore this message.
      """
    }
  end
end
