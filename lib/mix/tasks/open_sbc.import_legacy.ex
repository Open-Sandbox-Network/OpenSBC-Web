defmodule Mix.Tasks.OpenSbc.ImportLegacy do
  @shortdoc "Imports an export of the old Index database into an empty database"

  use Mix.Task

  @requirements ["app.start"]

  @impl Mix.Task
  def run([export_path]) do
    case OpenSbc.LegacyImport.Infrastructure.Importer.run(export_path) do
      {:ok, counts} ->
        counts
        |> Enum.sort()
        |> Enum.each(fn {table, count} -> Mix.shell().info("#{table}: #{count}") end)

      {:error, message} ->
        Mix.raise(message)
    end
  end

  def run(_arguments), do: Mix.raise("Usage: mix open_sbc.import_legacy PATH_TO_EXPORT")
end
