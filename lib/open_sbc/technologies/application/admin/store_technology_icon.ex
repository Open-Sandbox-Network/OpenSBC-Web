defmodule OpenSbc.Technologies.Application.Admin.StoreTechnologyIcon do
  @moduledoc false

  alias OpenSbc.Media.Application.StoreImage
  alias OpenSbc.Site.Domain.Admin.UploadMessage

  @spec call(Path.t() | nil) ::
          {:ok, %{optional(:icon_media_id) => String.t()}}
          | {:error, {:invalid, [{:icon, String.t()}]}}
  def call(nil), do: {:ok, %{}}

  def call(path) when is_binary(path) do
    case StoreImage.call(path, :technology_icon) do
      {:ok, image} ->
        {:ok, %{icon_media_id: image.id}}

      {:error, reason} ->
        {:error, {:invalid, [icon: UploadMessage.text(:technology_icon, reason)]}}
    end
  end
end
