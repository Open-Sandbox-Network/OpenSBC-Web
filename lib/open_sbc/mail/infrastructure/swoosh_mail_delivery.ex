defmodule OpenSbc.Mail.Infrastructure.SwooshMailDelivery do
  @moduledoc false

  @behaviour OpenSbc.Mail.Application.MailDelivery

  require Logger

  @impl true
  def deliver(message) do
    email =
      Swoosh.Email.new(
        to: message.to,
        from: Application.get_env(:open_sbc, :mail_from, "OpenSBC <noreply@open-sbc.org>"),
        subject: message.subject,
        text_body: message.text
      )

    case OpenSbc.Mailer.deliver(email) do
      {:ok, _metadata} ->
        :ok

      {:error, reason} ->
        Logger.warning("Email delivery failed: #{inspect(reason)}")
        {:error, :delivery_failed}
    end
  end
end
