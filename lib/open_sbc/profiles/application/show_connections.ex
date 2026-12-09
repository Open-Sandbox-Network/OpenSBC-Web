defmodule OpenSbc.Profiles.Application.ShowConnections do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Profiles.Application.{DiscordLinkRepository, UserSourceLinkRepository}
  alias OpenSbc.Profiles.Domain.SourceLinkEntry

  @type result :: %{
          discord: DiscordLinkRepository.link() | nil,
          source_links: [SourceLinkEntry.t()],
          source_link_limit: pos_integer()
        }

  @spec call(Viewer.t()) :: {:ok, result()}
  def call(%Viewer{} = viewer) do
    {:ok,
     %{
       discord: DiscordLinkRepository.impl().for_user(viewer.id),
       source_links: UserSourceLinkRepository.impl().list(viewer.id),
       source_link_limit: SourceLinkEntry.limit()
     }}
  end
end
