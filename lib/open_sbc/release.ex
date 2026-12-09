defmodule OpenSbc.Release do
  @moduledoc false

  @app :open_sbc

  def import_legacy(export_path) do
    {:ok, _started} = Application.ensure_all_started(@app)

    case OpenSbc.LegacyImport.Infrastructure.Importer.run(export_path) do
      {:ok, counts} ->
        counts |> Enum.sort() |> Enum.each(fn {table, count} -> IO.puts("#{table}: #{count}") end)

      {:error, message} ->
        IO.puts(:stderr, message)
        System.halt(1)
    end
  end
end
