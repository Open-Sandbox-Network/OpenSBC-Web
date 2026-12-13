defmodule OpenSbc.Media.Infrastructure.FfmpegImageProcessor do
  @moduledoc false

  @behaviour OpenSbc.Media.Application.ImageProcessor

  alias OpenSbc.Media.Domain.Image

  @timeout_ms 20_000
  @opaque_run_bytes 65_536
  @opaque_run :binary.copy(<<255>>, @opaque_run_bytes)
  @alpha_formats ~w(rgba bgra argb abgr rgba64be rgba64le bgra64be bgra64le ya8 ya16be ya16le pal8 yuva420p yuva422p yuva444p yuva420p10le yuva444p10le)

  @impl true
  def inspect_image(path) do
    arguments = [
      "-v",
      "error",
      "-max_pixels",
      Integer.to_string(Image.largest_pixel_count()),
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
         {width, ""} when width > 0 <- Integer.parse(width),
         {height, ""} when height > 0 <- Integer.parse(height) do
      {:ok, %{width: width, height: height, alpha_channel?: pixel_format in @alpha_formats}}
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

  @impl true
  def transparent?(path) do
    case within_timeout(fn -> scan_alpha_plane(path) end) do
      {:ok, transparent?} -> transparent?
      nil -> true
    end
  end

  defp scan_alpha_plane(path) do
    case System.find_executable("ffmpeg") do
      nil ->
        true

      executable ->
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

        {:spawn_executable, executable}
        |> Port.open([:binary, :exit_status, args: arguments])
        |> read_alpha_plane()
    end
  end

  defp read_alpha_plane(port) do
    receive do
      {^port, {:data, chunk}} -> if fully_opaque?(chunk), do: read_alpha_plane(port), else: true
      {^port, {:exit_status, status}} -> status != 0
    end
  end

  defp fully_opaque?(<<run::binary-size(@opaque_run_bytes), rest::binary>>),
    do: run == @opaque_run and fully_opaque?(rest)

  defp fully_opaque?(chunk), do: chunk == binary_part(@opaque_run, 0, byte_size(chunk))

  defp run(program, arguments) do
    case within_timeout(fn -> System.cmd(program, arguments, stderr_to_stdout: false) end) do
      {:ok, {output, 0}} -> {:ok, output}
      {:ok, {_output, status}} -> {:error, {:exit_status, status}}
      nil -> {:error, :timeout}
    end
  rescue
    error in ErlangError -> {:error, {:not_available, program, error.original}}
  end

  defp within_timeout(work) do
    task = Task.async(work)
    Task.yield(task, @timeout_ms) || Task.shutdown(task, :brutal_kill)
  end
end
