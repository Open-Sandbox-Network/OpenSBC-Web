defmodule OpenSbc.Directory.Domain.Naming do
  @moduledoc false

  @max_slug_length 60

  @spec slug(String.t()) :: String.t()
  def slug(name) do
    slug =
      name
      |> String.normalize(:nfd)
      |> String.replace(~r/[\x{0300}-\x{036f}]/u, "")
      |> String.downcase()
      |> String.replace(~r/[^a-z0-9]+/, "-")
      |> String.trim("-")
      |> String.slice(0, @max_slug_length)
      |> String.trim("-")

    if slug == "", do: "sandbox", else: slug
  end

  @spec unique_slug(String.t(), (String.t() -> boolean())) :: String.t()
  def unique_slug(name, taken?) do
    base = slug(name)

    Stream.iterate(1, &(&1 + 1))
    |> Stream.map(fn
      1 -> base
      number -> "#{base}-#{number}"
    end)
    |> Enum.find(&(not taken?.(&1)))
  end

  @spec discord_invite_code(String.t() | nil) :: String.t() | nil
  def discord_invite_code(nil), do: nil

  def discord_invite_code(value) do
    code =
      value
      |> String.trim()
      |> String.replace(
        ~r{^(https?://)?(www\.)?(discord\.gg|discord\.com/invite|discordapp\.com/invite)/}i,
        ""
      )
      |> String.replace(~r{^\.?gg/}i, "")
      |> String.trim("/")

    if Regex.match?(~r/^[A-Za-z0-9-]{2,64}$/, code), do: code, else: nil
  end
end
