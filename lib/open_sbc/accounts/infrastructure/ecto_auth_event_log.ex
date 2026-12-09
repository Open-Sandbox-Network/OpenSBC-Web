defmodule OpenSbc.Accounts.Infrastructure.EctoAuthEventLog do
  @moduledoc false

  @behaviour OpenSbc.Accounts.Application.AuthEventLog

  require Logger

  alias OpenSbc.Accounts.Infrastructure.AuthEventRecord
  alias OpenSbc.Repo

  @impl true
  def record(event) do
    Repo.insert!(%AuthEventRecord{
      user_id: event.user_id,
      username: truncate(event.username, 190),
      event: truncate(event.event, 40),
      outcome: Atom.to_string(event.outcome),
      reason: truncate(event.reason, 60),
      ip: truncate(event.ip, 45),
      user_agent: truncate(event.user_agent, 255)
    })

    :ok
  rescue
    exception ->
      Logger.warning("Could not record the #{event.event} event: #{Exception.message(exception)}")
      :ok
  end

  defp truncate(nil, _max_length), do: nil
  defp truncate(value, max_length), do: String.slice(value, 0, max_length)
end
