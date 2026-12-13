defmodule OpenSbc.Media.Application.StoreImage do
  @moduledoc false

  alias OpenSbc.Media.Application.{ImageProcessor, ImageRepository, MediaStore}
  alias OpenSbc.Media.Domain.{Image, ImageFormat}

  @type error ::
          :empty
          | :too_large
          | :unsupported_image
          | :too_many_pixels
          | :unreadable
          | :storage_failed

  @spec call(Path.t(), Image.slot()) :: {:ok, Image.t()} | {:error, error()}
  def call(upload_path, slot) do
    limits = Image.slot_limits(slot)

    with {:ok, bytes} <- read(upload_path, limits.max_bytes),
         {:ok, format} <- detect(bytes, slot),
         {:ok, facts} <- inspect_image(upload_path),
         :ok <- check_dimensions(facts, limits.max_side),
         original_file = ImageFormat.content_file_name(bytes, format),
         :ok <- store(original_file, bytes),
         display_file = maybe_encode_display(upload_path, format, facts, slot) do
      ImageRepository.impl().insert(%Image{
        id: nil,
        original_file: original_file,
        original_type: ImageFormat.mime_type(format),
        original_size: byte_size(bytes),
        display_file: display_file,
        width: facts.width,
        height: facts.height
      })
    end
  end

  defp read(path, max_bytes) do
    case File.stat(path) do
      {:ok, %File.Stat{size: 0}} -> {:error, :empty}
      {:ok, %File.Stat{size: size}} when size > max_bytes -> {:error, :too_large}
      {:ok, _stat} -> File.read(path) |> normalise_read()
      {:error, _reason} -> {:error, :unreadable}
    end
  end

  defp normalise_read({:ok, bytes}), do: {:ok, bytes}
  defp normalise_read({:error, _reason}), do: {:error, :unreadable}

  defp detect(bytes, :technology_icon) do
    case ImageFormat.detect(bytes) do
      {:ok, :png} -> {:ok, :png}
      _other -> {:error, :unsupported_image}
    end
  end

  defp detect(bytes, _slot) do
    with {:ok, format} <- ImageFormat.detect(bytes),
         true <- ImageFormat.uploadable?(format) do
      {:ok, format}
    else
      _other -> {:error, :unsupported_image}
    end
  end

  defp inspect_image(path) do
    case ImageProcessor.impl().inspect_image(path) do
      {:ok, facts} -> {:ok, facts}
      {:error, _reason} -> {:error, :unreadable}
    end
  end

  defp check_dimensions(%{width: width, height: height}, max_side)
       when width <= max_side and height <= max_side,
       do: :ok

  defp check_dimensions(_facts, _max_side), do: {:error, :too_many_pixels}

  defp store(file_name, bytes) do
    case MediaStore.impl().put(file_name, bytes) do
      :ok -> :ok
      {:error, _reason} -> {:error, :storage_failed}
    end
  end

  defp maybe_encode_display(_path, :gif, _facts, _slot), do: nil
  defp maybe_encode_display(_path, _format, _facts, :technology_icon), do: nil

  defp maybe_encode_display(path, _format, facts, _slot) do
    if facts.alpha_channel? and ImageProcessor.impl().transparent?(path),
      do: nil,
      else: encode_display(path)
  end

  defp encode_display(path) do
    target = MediaStore.impl().scratch_path("avif")

    try do
      with :ok <- ImageProcessor.impl().encode_avif(path, target),
           {:ok, avif} <- File.read(target),
           display_file = ImageFormat.content_file_name(avif, :avif),
           :ok <- MediaStore.impl().put(display_file, avif) do
        display_file
      else
        _failure -> nil
      end
    after
      File.rm(target)
    end
  end
end
