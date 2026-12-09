defmodule OpenSbcWeb.SettingsHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  embed_templates "settings_html/*"

  def sections do
    [
      %{
        title: "Profile",
        href: ~p"/settings/profile",
        icon: "user",
        summary: "Your display name, bio, avatar and banner."
      },
      %{
        title: "Sandboxes",
        href: ~p"/settings/sandboxes",
        icon: "heart",
        summary: "Your favourite sandboxes and the names you use in them."
      },
      %{
        title: "Security",
        href: ~p"/settings/security",
        icon: "shield",
        summary: "Email address, password, two-factor authentication and passkeys."
      },
      %{
        title: "Connections",
        href: ~p"/settings/connections",
        icon: "globe",
        summary: "Your Discord account and links to your work elsewhere."
      }
    ]
  end
end
