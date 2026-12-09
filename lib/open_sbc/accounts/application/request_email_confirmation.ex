defmodule OpenSbc.Accounts.Application.RequestEmailConfirmation do
  @moduledoc false

  alias OpenSbc.Accounts.Application.{AccountRepository, RecordAuthEvent, SendEmailConfirmation}
  alias OpenSbc.Accounts.Domain.{Credentials, Viewer}
  alias OpenSbc.Protection.Application.CheckRate

  @limit 3
  @window_seconds 3600

  @spec call(Viewer.t(), term(), RecordAuthEvent.client(), (String.t() -> String.t())) ::
          :ok
          | {:error, :rate_limited | :delivery_failed | {:invalid, [{atom(), String.t()}]}}
  def call(%Viewer{} = viewer, email_input, client, link_for) do
    email = Credentials.email(email_input)

    with :ok <- CheckRate.call("email-verify-resend", viewer.id, @limit, @window_seconds),
         :ok <- validate(email),
         :ok <- ensure_available(email, viewer.id),
         :ok <- SendEmailConfirmation.call(viewer.id, email, link_for) do
      RecordAuthEvent.call("email-verify-request", :success, client,
        user_id: viewer.id,
        username: viewer.username
      )
    end
  end

  defp validate(email) do
    case Credentials.email_problem(email) do
      nil -> :ok
      problem -> {:error, {:invalid, [email: problem]}}
    end
  end

  defp ensure_available(email, user_id) do
    if AccountRepository.impl().email_taken?(email, user_id),
      do: {:error, {:invalid, [email: "That address cannot be used. Try another."]}},
      else: :ok
  end
end
