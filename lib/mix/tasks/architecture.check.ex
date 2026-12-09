defmodule Mix.Tasks.Architecture.Check do
  @shortdoc "Fails when a source file breaks the Clean Architecture dependency rule"

  use Mix.Task

  @allowed %{
    domain: [:domain],
    application: [:domain, :application],
    infrastructure: [:domain, :application, :infrastructure],
    presentation: [:domain, :application, :presentation]
  }

  @shared_infrastructure ["lib/open_sbc/repo.ex", "lib/open_sbc/mailer.ex"]
  @composition_root [
    "lib/open_sbc.ex",
    "lib/open_sbc/application.ex",
    "lib/open_sbc/adapters.ex",
    "lib/open_sbc/release.ex"
  ]

  @impl Mix.Task
  def run(_arguments) do
    graph_path = Path.join(Mix.Project.build_path(), "architecture_graph.json")
    Mix.Task.run("xref", ["graph", "--format", "json", "--output", graph_path])

    violations =
      graph_path
      |> File.read!()
      |> JSON.decode!()
      |> Enum.flat_map(&violations_for_source/1)
      |> Enum.sort()

    case violations do
      [] ->
        Mix.shell().info("Architecture check passed.")

      _ ->
        shell = Mix.shell()
        Enum.each(violations, &shell.error/1)
        Mix.raise("Architecture check failed with #{length(violations)} violation(s).")
    end
  end

  defp violations_for_source({source, sinks}) do
    case layer_of(source) do
      :unchecked ->
        []

      {:unclassified, reason} ->
        ["#{source}: #{reason}"]

      source_layer ->
        for {sink, _label} <- sinks,
            sink_layer = layer_of(sink),
            is_atom(sink_layer),
            sink_layer != :unchecked,
            sink_layer not in Map.fetch!(@allowed, source_layer) do
          "#{source} (#{source_layer}) depends on #{sink} (#{sink_layer})"
        end
    end
  end

  defp layer_of(path) do
    cond do
      not String.starts_with?(path, "lib/") -> :unchecked
      String.starts_with?(path, "lib/mix/") -> :unchecked
      path in @composition_root -> :unchecked
      path in @shared_infrastructure -> :infrastructure
      String.starts_with?(path, "lib/open_sbc_web") -> :presentation
      true -> context_layer(Path.split(path))
    end
  end

  defp context_layer(["lib", "open_sbc", _context, layer | _rest])
       when layer in ["domain", "application", "infrastructure"],
       do: String.to_existing_atom(layer)

  defp context_layer(_parts),
    do: {:unclassified, "sits outside a context layer folder"}
end
