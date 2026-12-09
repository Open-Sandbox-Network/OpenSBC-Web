defmodule OpenSbc.Mail.Application.MailDelivery do
  @moduledoc false

  alias OpenSbc.Mail.Domain.Message

  @callback deliver(Message.t()) :: :ok | {:error, term()}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
