defmodule OpenSbc.Directory.Application.Listings.StoreListingImages do
  @moduledoc false

  alias OpenSbc.Directory.Domain.Listings.UploadMessages
  alias OpenSbc.Media.Application.StoreImage

  @type uploads :: %{icon: Path.t() | nil, banner: Path.t() | nil}

  @slots [icon: {:sandbox_icon, :icon_media_id}, banner: {:sandbox_banner, :banner_media_id}]

  @spec call(uploads()) ::
          {:ok,
           %{optional(:icon_media_id) => String.t(), optional(:banner_media_id) => String.t()}}
          | {:error, {:invalid, [{atom(), String.t()}]}}
  def call(uploads) do
    Enum.reduce_while(@slots, {:ok, %{}}, fn {field, {slot, column}}, {:ok, stored} ->
      case store(Map.get(uploads, field), slot) do
        :skip ->
          {:cont, {:ok, stored}}

        {:ok, image} ->
          {:cont, {:ok, Map.put(stored, column, image.id)}}

        {:error, reason} ->
          {:halt, {:error, {:invalid, [{field, UploadMessages.message(slot, reason)}]}}}
      end
    end)
  end

  defp store(nil, _slot), do: :skip

  defp store(path, slot) do
    case StoreImage.call(path, slot) do
      {:error, :empty} -> :skip
      result -> result
    end
  end
end
