defmodule OpenSbc.Community.Application.StoreUpdateCover do
  @moduledoc false

  alias OpenSbc.Media.Application.StoreImage
  alias OpenSbc.Media.Domain.Image

  @slot :update_cover

  @spec call(Path.t() | nil) ::
          {:ok, String.t() | nil} | {:error, {:invalid, [{:cover, String.t()}]}}
  def call(nil), do: {:ok, nil}

  def call(upload_path) when is_binary(upload_path) do
    case StoreImage.call(upload_path, @slot) do
      {:ok, %Image{id: id}} -> {:ok, id}
      {:error, :empty} -> {:ok, nil}
      {:error, reason} -> {:error, {:invalid, [cover: message(reason)]}}
    end
  end

  defp message(:too_large) do
    megabytes = div(Image.slot_limits(@slot).max_bytes, 1024 * 1024)
    "Use an image of #{megabytes} MB or less."
  end

  defp message(:too_many_pixels) do
    "Use an image of at most #{Image.slot_limits(@slot).max_side} pixels on each side."
  end

  defp message(:unsupported_image), do: "Use a PNG, JPEG, WebP or GIF image."
  defp message(:unreadable), do: "That image could not be read. Try another file."
  defp message(_storage_failed), do: "The image could not be saved. Try again in a moment."
end
