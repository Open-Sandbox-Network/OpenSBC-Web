defmodule OpenSbc.Accounts.Application.ConfirmEmail do
  @moduledoc false

  alias OpenSbc.Accounts.Application.{AccountTokenStore, RecordAuthEvent}
  alias OpenSbc.Accounts.Domain.LinkToken

  @spec call(term(), RecordAuthEvent.client()) ::
          {:ok, pos_integer()} | {:error, :invalid | :email_taken}
  def call(token, client) do
    with :ok <- well_formed(token),
         {:ok, user_id} <- AccountTokenStore.impl().confirm_email(LinkToken.digest(token)) do
      RecordAuthEvent.call("email-verified", :success, client, user_id: user_id)
      {:ok, user_id}
    end
  end

  defp well_formed(token) do
    if LinkToken.well_formed?(token), do: :ok, else: {:error, :invalid}
  end
end
