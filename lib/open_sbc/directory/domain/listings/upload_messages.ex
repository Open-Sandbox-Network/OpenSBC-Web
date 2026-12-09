defmodule OpenSbc.Directory.Domain.Listings.UploadMessages do
  @moduledoc false

  alias OpenSbc.Media.Domain.Image

  @nouns %{sandbox_icon: "icon", sandbox_banner: "banner", screenshot: "screenshot"}

  @spec message(:sandbox_icon | :sandbox_banner | :screenshot, atom()) :: String.t()
  def message(slot, reason) do
    noun = Map.fetch!(@nouns, slot)
    limits = Image.slot_limits(slot)
    describe(reason, noun, limits)
  end

  @spec missing_screenshot() :: String.t()
  def missing_screenshot, do: "Choose a screenshot to upload."

  defp describe(:too_many_pixels, noun, %{max_side: side}),
    do: "Use a #{noun} of at most #{side} by #{side} pixels."

  defp describe(:unreadable, noun, _limits),
    do: "We could not read that #{noun}. Try another file."

  defp describe(:storage_failed, noun, _limits),
    do: "We could not save the #{noun}. Try again in a moment."

  defp describe(_reason, noun, %{max_bytes: bytes}),
    do: "Use a PNG, JPEG, WebP or GIF #{noun} up to #{div(bytes, 1024 * 1024)} MB."
end
