defmodule OpenSbc.Mail.Application.SendMessage do
  @moduledoc false

  alias OpenSbc.Mail.Application.MailDelivery
  alias OpenSbc.Mail.Domain.Message

  @spec call(Message.t()) :: :ok | {:error, term()}
  def call(%Message{} = message), do: MailDelivery.impl().deliver(message)
end
