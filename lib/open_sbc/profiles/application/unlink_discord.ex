defmodule OpenSbc.Profiles.Application.UnlinkDiscord do
  @moduledoc false

  alias OpenSbc.Accounts.Application.RecordAuthEvent
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Profiles.Application.DiscordLinkRepository

  @type context :: %{ip: String.t(), user_agent: String.t() | nil}

  @spec call(Viewer.t(), context()) :: {:ok, :unlinked}
  def call(%Viewer{} = viewer, context) do
    :ok = DiscordLinkRepository.impl().unlink(viewer.id)

    :ok =
      RecordAuthEvent.call(
        "discord-unlink",
        :success,
        %{ip: Map.get(context, :ip), user_agent: Map.get(context, :user_agent)},
        user_id: viewer.id,
        username: viewer.username
      )

    {:ok, :unlinked}
  end
end
