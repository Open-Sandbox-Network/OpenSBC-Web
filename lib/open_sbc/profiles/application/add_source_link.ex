defmodule OpenSbc.Profiles.Application.AddSourceLink do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Profiles.Application.UserSourceLinkRepository
  alias OpenSbc.Profiles.Domain.SourceLinkEntry
  alias OpenSbc.Protection.Application.CheckRate

  @hourly_additions 30
  @duplicate {:error, {:invalid, [url: "That link is already listed."]}}

  @type attributes :: %{url: term(), forge: term(), label: term()}

  @spec call(Viewer.t(), attributes()) ::
          {:ok, SourceLinkEntry.t()}
          | {:error, :rate_limited | {:invalid, [{atom(), String.t()}]}}
  def call(%Viewer{} = viewer, attributes) do
    links = UserSourceLinkRepository.impl()

    with {:ok, link, label} <- SourceLinkEntry.validate(attributes),
         :ok <- SourceLinkEntry.check_room(links.count(viewer.id)),
         :ok <- not_listed(links, viewer.id, link.url),
         :ok <- CheckRate.call("profile-source-link", viewer.id, @hourly_additions, 3600) do
      case links.add(viewer.id, link, label) do
        {:ok, entry} -> {:ok, entry}
        {:error, :duplicate} -> @duplicate
      end
    end
  end

  defp not_listed(links, user_id, url) do
    if links.listed?(user_id, url), do: @duplicate, else: :ok
  end
end
