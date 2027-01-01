defmodule OpenSbc.Support.Domain.IssueDiagnosis do
  @moduledoc false

  def analyze(description, events, database_reachable?) do
    recent_server_errors = Enum.count(events, &(&1.status_code >= 500))

    cond do
      recent_server_errors > 0 ->
        "I found #{recent_server_errors} recent server error(s) in your consented diagnostics. " <>
          "The latest affected page was #{List.first(events).path}. Support can use this to investigate."

      not database_reachable? ->
        "The service cannot currently reach its database. This may explain the issue; please try again later."

      mentions?(description, ["sign in", "login", "password", "passkey"]) ->
        "This sounds like a sign-in issue. Check that your account email is verified and try another sign-in method if available."

      mentions?(description, ["slow", "timeout", "loading", "unavailable"]) ->
        "This may be a temporary availability issue. Refresh once, then include the page and time it occurred if it continues."

      true ->
        "I couldn't match this to a known failure. Your ticket is saved for the support team to investigate."
    end
  end

  defp mentions?(text, terms) do
    normalized = String.downcase(text)
    Enum.any?(terms, &String.contains?(normalized, &1))
  end
end
