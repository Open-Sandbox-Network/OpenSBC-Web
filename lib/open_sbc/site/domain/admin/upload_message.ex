defmodule OpenSbc.Site.Domain.Admin.UploadMessage do
  @moduledoc false

  @type kind :: :icon | :banner | :technology_icon

  @spec text(kind(), atom()) :: String.t()
  def text(:technology_icon, reason)
      when reason in [:too_large, :unsupported_image, :too_many_pixels],
      do: "Use a PNG icon of at most 64 by 64 pixels and 64 KB."

  def text(:icon, reason) when reason in [:too_large, :unsupported_image],
    do: "Use a PNG, JPEG, WebP or GIF icon up to 2 MB."

  def text(:banner, reason) when reason in [:too_large, :unsupported_image],
    do: "Use a PNG, JPEG, WebP or GIF banner up to 4 MB."

  def text(_kind, :too_many_pixels), do: "This image is too large. Choose a smaller one."
  def text(_kind, :empty), do: "The chosen file is empty. Choose another image."
  def text(_kind, :storage_failed), do: "We could not save the image. Try again in a moment."
  def text(_kind, _reason), do: "We could not read the image. Try another file."
end
