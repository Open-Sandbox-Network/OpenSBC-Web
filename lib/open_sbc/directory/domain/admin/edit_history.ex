defmodule OpenSbc.Directory.Domain.Admin.EditHistory do
  @moduledoc false

  @max_length 1000

  @order [
    :name,
    :website_url,
    :website_status,
    :client_status,
    :dimension,
    :access_stage,
    :discord_invite,
    :community_url,
    :description,
    :tags,
    :notice,
    :community_notice,
    :published,
    :locked
  ]

  @labels %{
    "created" => "Created",
    "name" => "Name",
    "website_url" => "Website address",
    "website_status" => "Website status",
    "client_status" => "Client status",
    "dimension" => "Dimension",
    "access_stage" => "Access stage",
    "vanity_invite" => "Discord invite",
    "discord_invite" => "Discord invite",
    "alt_invite_url" => "Community link",
    "community_url" => "Community link",
    "description" => "Description",
    "tags" => "Tags",
    "icon" => "Icon",
    "banner" => "Banner",
    "screenshot_added" => "Screenshot added",
    "screenshot_removed" => "Screenshot removed",
    "notice" => "Notice",
    "community_notice" => "Community notice",
    "published" => "Published",
    "unpublished" => "Hidden",
    "locked" => "Locked",
    "unlocked" => "Unlocked",
    "owner" => "Owner"
  }

  @spec changes(map(), map()) :: {map(), [String.t()]}
  def changes(current, attrs) do
    fields =
      Enum.filter(@order, fn field ->
        Map.has_key?(attrs, field) and
          comparable(Map.get(current, field)) != comparable(Map.fetch!(attrs, field))
      end)

    {Map.take(attrs, fields), Enum.map(fields, &token(&1, Map.fetch!(attrs, &1)))}
  end

  @spec join([String.t()]) :: String.t()
  def join(tokens), do: tokens |> Enum.join(",") |> String.slice(0, @max_length)

  @spec describe(String.t() | nil) :: [String.t()]
  def describe(nil), do: []

  def describe(fields) do
    fields
    |> String.split(",", trim: true)
    |> Enum.map(fn token -> Map.get(@labels, token, token) end)
  end

  defp token(:published, true), do: "published"
  defp token(:published, false), do: "unpublished"
  defp token(:locked, true), do: "locked"
  defp token(:locked, false), do: "unlocked"
  defp token(:discord_invite, _value), do: "vanity_invite"
  defp token(:community_url, _value), do: "alt_invite_url"
  defp token(field, _value), do: Atom.to_string(field)

  defp comparable(nil), do: ""
  defp comparable(value) when is_binary(value), do: value
  defp comparable(value), do: to_string(value)
end
