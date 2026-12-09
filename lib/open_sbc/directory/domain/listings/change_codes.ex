defmodule OpenSbc.Directory.Domain.Listings.ChangeCodes do
  @moduledoc false

  alias OpenSbc.Directory.Domain.Listings.ListingFields

  @field_codes [
    name: "name",
    website_url: "website_url",
    website_status: "website_status",
    client_status: "client_status",
    dimension: "dimension",
    access_stage: "access_stage",
    discord_invite: "vanity_invite",
    community_url: "alt_invite_url",
    description: "description",
    tags: "tags"
  ]

  @image_codes [icon_media_id: "icon", banner_media_id: "banner"]

  @max_entry_length 1000

  @spec changes(ListingFields.t(), ListingFields.t()) :: map()
  def changes(%ListingFields{} = current, %ListingFields{} = submitted) do
    for {field, _code} <- @field_codes,
        comparable(Map.fetch!(current, field)) != comparable(Map.fetch!(submitted, field)),
        into: %{},
        do: {field, Map.fetch!(submitted, field)}
  end

  @spec codes(map()) :: [String.t()]
  def codes(changes) do
    for {field, code} <- @field_codes ++ @image_codes, Map.has_key?(changes, field), do: code
  end

  @spec created() :: String.t()
  def created, do: "created"

  @spec screenshot_added() :: String.t()
  def screenshot_added, do: "screenshot_added"

  @spec screenshot_removed() :: String.t()
  def screenshot_removed, do: "screenshot_removed"

  @spec history_entry([String.t()]) :: String.t()
  def history_entry(codes), do: codes |> Enum.join(",") |> String.slice(0, @max_entry_length)

  defp comparable(nil), do: ""
  defp comparable(value), do: to_string(value)
end
