defmodule OpenSbc.Profiles.Application.ShowProfileSettings do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Profiles.Application.ProfileRepository

  @type settings :: %{
          display_name: String.t() | nil,
          bio: String.t() | nil,
          avatar_file: String.t() | nil,
          banner_file: String.t() | nil,
          sandbox_icons: [ProfileRepository.icon_choice()]
        }

  @spec call(Viewer.t()) :: {:ok, settings()} | {:error, :not_found}
  def call(%Viewer{} = viewer) do
    profiles = ProfileRepository.impl()

    with {:ok, editable} <- profiles.editable_profile(viewer.id) do
      {:ok, Map.put(editable, :sandbox_icons, profiles.owned_sandbox_icons(viewer.id))}
    end
  end
end
