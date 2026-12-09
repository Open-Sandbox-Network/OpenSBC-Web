defmodule OpenSbcWeb.ProfileSettingsHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  alias OpenSbc.Profiles.Domain.{Profile, ProfileDetails}
  alias OpenSbcWeb.MediaUrls

  embed_templates "profile_settings_html/*"

  @image_types "image/png,image/jpeg,image/webp,image/gif"

  def image_types, do: @image_types

  def icon_options(sandbox_icons),
    do: Enum.map(sandbox_icons, &{&1.name, Integer.to_string(&1.id)})

  def display_name(settings, username),
    do: Profile.name(%{display_name: settings.display_name, username: username})
end
