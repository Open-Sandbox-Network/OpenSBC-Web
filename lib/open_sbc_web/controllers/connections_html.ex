defmodule OpenSbcWeb.ConnectionsHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.ProfileComponents

  alias OpenSbc.Profiles.Domain.{DiscordIdentity, SourceLink, SourceLinkEntry}

  embed_templates "connections_html/*"

  def forge_options do
    [
      {"Detect from the address", "auto"}
      | Enum.map(SourceLink.forges(), fn {id, label} -> {label, id} end)
    ]
  end
end
