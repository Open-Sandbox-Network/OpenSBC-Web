defmodule OpenSbc.Profiles.Infrastructure.ReqDiscordOAuth do
  @moduledoc false

  @behaviour OpenSbc.Profiles.Application.DiscordOAuth

  @token_url "https://discord.com/api/oauth2/token"
  @identity_url "https://discord.com/api/users/@me"
  @request_options [
    connect_options: [timeout: 5_000],
    receive_timeout: 10_000,
    retry: false,
    redirect: false
  ]

  @impl true
  def exchange_code(code, redirect_uri, %{client_id: client_id, client_secret: client_secret}) do
    form = [
      client_id: client_id,
      client_secret: client_secret,
      grant_type: "authorization_code",
      code: code,
      redirect_uri: redirect_uri
    ]

    case Req.post(@token_url, [form: form] ++ @request_options) do
      {:ok, %Req.Response{status: 200, body: %{"access_token" => token}}}
      when is_binary(token) and token != "" ->
        {:ok, token}

      {:ok, %Req.Response{}} ->
        {:error, :rejected}

      {:error, _exception} ->
        {:error, :unreachable}
    end
  end

  @impl true
  def fetch_identity(access_token) do
    case Req.get(@identity_url, [auth: {:bearer, access_token}] ++ @request_options) do
      {:ok, %Req.Response{status: 200, body: %{} = profile}} -> {:ok, profile}
      {:ok, %Req.Response{}} -> {:error, :unreadable}
      {:error, _exception} -> {:error, :unreachable}
    end
  end
end
