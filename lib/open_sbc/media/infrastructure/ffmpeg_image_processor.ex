defmodule OpenSbc.Media.Infrastructure.FfmpegImageProcessor do
  @moduledoc false

  @behaviour OpenSbc.Media.Application.ImageProcessor

  @timeout_ms 20_000
  @alpha_formats ~w(rgba bgra argb abgr rgba64be rgba64le bgra64be bgra64le ya8 ya16be ya16le pal8 yuva420p yuva422p yuva444p yuva420p10le yuva444p10le)

  @impl true
  def inspect_image(path) do
    arguments = [
      "-v",
      "error",
      "-select_streams",
      "v:0",
      "-show_entries",
      "stream=width,height,pix_fmt",
      "-of",
      "csv=p=0:s=,",
      path
    ]

    with {:ok, output} <- run("ffprobe", arguments),
         [width, height, pixel_format | _] <- output |> String.trim() |> String.split(","),
         {width, ""} <- Integer.parse(width),
         {height, ""} <- Integer.parse(height) do
      {:ok, %{width: width, height: height, transparent?: transparent?(path, pixel_format)}}
    else
      {:error, reason} -> {:error, reason}
      _unexpected -> {:error, :unreadable_image}
    end
  end

  @impl true
  def encode_avif(source, target) do
    arguments = [
      "-y",
      "-v",
      "error",
      "-i",
      source,
      "-map_metadata",
      "-1",
      "-frames:v",
      "1",
      "-c:v",
      "libaom-av1",
      "-crf",
      "30",
      "-still-picture",
      "1",
      "-cpu-used",
      "4",
      "-pix_fmt",
      "yuv420p",
      target
    ]

    case run("ffmpeg", arguments) do
      {:ok, _output} -> if File.exists?(target), do: :ok, else: {:error, :no_output}
      {:error, reason} -> {:error, reason}
    end
  end

  defp transparent?(_path, pixel_format) when pixel_format not in @alpha_formats, do: false

  defp transparent?(path, _pixel_format) do
    arguments = [
      "-v",
      "quiet",
      "-i",
      path,
      "-vf",
      "alphaextract",
      "-f",
      "rawvideo",
      "-pix_fmt",
      "gray",
      "-"
    ]

    case run("ffmpeg", arguments) do
      {:ok, alpha_plane} -> alpha_plane != :binary.copy(<<255>>, byte_size(alpha_plane))
      {:error, _reason} -> true
    end
  end

  defp run(program, arguments) do
    task =
      Task.async(fn ->
        System.cmd(program, arguments, stderr_to_stdout: false)
      end)

    case Task.yield(task, @timeout_ms) || Task.shutdown(task, :brutal_kill) do
      {:ok, {output, 0}} -> {:ok, output}
      {:ok, {_output, status}} -> {:error, {:exit_status, status}}
      nil -> {:error, :timeout}
    end
  rescue
    error in ErlangError -> {:error, {:not_available, program, error.original}}
  end
end
