defmodule OpenSbc.Media.Domain.ImageFormat do
  @moduledoc false

  @formats %{
    png: %{type: "image/png", extension: "png"},
    jpeg: %{type: "image/jpeg", extension: "jpg"},
    webp: %{type: "image/webp", extension: "webp"},
    gif: %{type: "image/gif", extension: "gif"},
    avif: %{type: "image/avif", extension: "avif"}
  }

  @type format :: :png | :jpeg | :webp | :gif | :avif

  @spec detect(binary()) :: {:ok, format()} | {:error, :unsupported_image}
  def detect(<<137, 80, 78, 71, 13, 10, 26, 10, _rest::binary>>), do: {:ok, :png}
  def detect(<<0xFF, 0xD8, 0xFF, _rest::binary>>), do: {:ok, :jpeg}
  def detect(<<"RIFF", _size::binary-size(4), "WEBP", _rest::binary>>), do: {:ok, :webp}
  def detect(<<"GIF87a", _rest::binary>>), do: {:ok, :gif}
  def detect(<<"GIF89a", _rest::binary>>), do: {:ok, :gif}
  def detect(<<_size::binary-size(4), "ftypavif", _rest::binary>>), do: {:ok, :avif}
  def detect(_bytes), do: {:error, :unsupported_image}

  @spec uploadable?(format()) :: boolean()
  def uploadable?(format), do: format in [:png, :jpeg, :webp, :gif]

  @spec mime_type(format()) :: String.t()
  def mime_type(format), do: @formats |> Map.fetch!(format) |> Map.fetch!(:type)

  @spec extension(format()) :: String.t()
  def extension(format), do: @formats |> Map.fetch!(format) |> Map.fetch!(:extension)

  @spec content_file_name(binary(), format()) :: String.t()
  def content_file_name(bytes, format) do
    digest = :crypto.hash(:sha256, bytes) |> Base.encode16(case: :lower)
    binary_part(digest, 0, 2) <> "/" <> digest <> "." <> extension(format)
  end
end
