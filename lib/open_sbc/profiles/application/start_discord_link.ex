defmodule OpenSbc.Profiles.Application.StartDiscordLink do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Profiles.Application.DiscordOAuth
  alias OpenSbc.Profiles.Domain.DiscordLinkAttempt
  alias OpenSbc.Protection.Application.CheckRate

  @hourly_attempts 10

  @spec call(Viewer.t(), DiscordOAuth.credentials() | nil, String.t()) ::
          {:ok, %{authorise_url: String.t(), attempt: DiscordLinkAttempt.t()}}
          | {:error, :not_configured | :rate_limited}
  def call(%Viewer{}, nil, _redirect_uri), do: {:error, :not_configured}

  def call(%Viewer{} = viewer, %{client_id: client_id}, redirect_uri) do
    with :ok <- CheckRate.call("profile-discord-link", viewer.id, @hourly_attempts, 3600) do
      state = 32 |> :crypto.strong_rand_bytes() |> Base.url_encode64(padding: false)
      now = DateTime.utc_now() |> DateTime.truncate(:second)

      {:ok,
       %{
         authorise_url: DiscordLinkAttempt.authorise_url(client_id, redirect_uri, state),
         attempt: DiscordLinkAttempt.new(state, viewer.id, now)
       }}
    end
  end
end
