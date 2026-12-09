defmodule OpenSbc.Accounts.Application.RecordAuthEvent do
  @moduledoc false

  alias OpenSbc.Accounts.Application.AuthEventLog
  alias OpenSbc.Accounts.Domain.AuthEvent

  @type client :: %{ip: String.t(), user_agent: String.t() | nil}

  @spec call(String.t(), AuthEvent.outcome(), client(), keyword()) :: :ok
  def call(event, outcome, client, details \\ []) do
    AuthEventLog.impl().record(%AuthEvent{
      event: event,
      outcome: outcome,
      reason: details[:reason],
      user_id: details[:user_id],
      username: details[:username],
      ip: client.ip,
      user_agent: client.user_agent
    })
  end
end
