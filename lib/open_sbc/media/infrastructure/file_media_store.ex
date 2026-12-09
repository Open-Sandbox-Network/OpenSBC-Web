defmodule OpenSbc.Media.Infrastructure.FileMediaStore do
  @moduledoc false

  @behaviour OpenSbc.Media.Application.MediaStore

  @impl true
  def put(file_name, bytes) do
    path = Path.join(root(), file_name)

    if File.exists?(path) do
      :ok
    else
      temporary = path <> "." <> random_suffix() <> ".partial"

      with :ok <- File.mkdir_p(Path.dirname(path)),
           :ok <- File.write(temporary, bytes) do
        case File.rename(temporary, path) do
          :ok ->
            :ok

          {:error, reason} ->
            File.rm(temporary)
            if File.exists?(path), do: :ok, else: {:error, reason}
        end
      end
    end
  end

  @impl true
  def scratch_path(extension) do
    Path.join(System.tmp_dir!(), "open_sbc_" <> random_suffix() <> "." <> extension)
  end

  defp random_suffix, do: Base.url_encode64(:crypto.strong_rand_bytes(12), padding: false)

  defp root, do: Application.fetch_env!(:open_sbc, :media_path)
end
