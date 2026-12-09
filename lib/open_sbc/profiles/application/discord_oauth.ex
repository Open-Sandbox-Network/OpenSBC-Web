defmodule OpenSbc.Profiles.Application.DiscordOAuth do
  @moduledoc false

  @type credentials :: %{client_id: String.t(), client_secret: String.t()}

  @callback exchange_code(code :: String.t(), redirect_uri :: String.t(), credentials()) ::
              {:ok, access_token :: String.t()} | {:error, :rejected | :unreachable}
  @callback fetch_identity(access_token :: String.t()) ::
              {:ok, map()} | {:error, :unreadable | :unreachable}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
