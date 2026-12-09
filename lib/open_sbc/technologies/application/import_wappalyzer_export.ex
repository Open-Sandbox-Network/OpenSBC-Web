defmodule OpenSbc.Technologies.Application.ImportWappalyzerExport do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer

  alias OpenSbc.Technologies.Application.{
    StackManagement,
    StackRepository,
    TechnologyCatalogue
  }

  alias OpenSbc.Technologies.Domain.{
    FormInput,
    StackAccess,
    TechnologySlug,
    WappalyzerExport
  }

  @max_bytes 524_288
  @max_names 500
  @max_url_length 200
  @name_max_length 80

  @type result :: %{
          url: String.t(),
          attached: non_neg_integer(),
          already_listed: non_neg_integer(),
          created: non_neg_integer(),
          skipped: [String.t()]
        }

  @spec call(Viewer.t() | nil, String.t(), Path.t() | nil) ::
          {:ok, result()}
          | {:error, :not_found | :forbidden | {:invalid, [{atom(), String.t()}]}}
  def call(viewer, sandbox_slug, upload_path) do
    with {:ok, sandbox} <- StackManagement.open(sandbox_slug, viewer),
         {:ok, csv} <- read_export(upload_path),
         {:ok, export} <- parse(csv) do
      {:ok, result} =
        StackRepository.impl().import_entries(
          sandbox.id,
          entries(export),
          viewer.id,
          StackAccess.create_missing?(viewer)
        )

      StackManagement.record(
        viewer,
        sandbox,
        "import_technologies",
        nil,
        "#{result.attached} attached"
      )

      {:ok, Map.put(result, :url, String.slice(export.url, 0, @max_url_length))}
    end
  end

  defp read_export(nil), do: invalid("Choose a Wappalyzer CSV export to import.")

  defp read_export(path) when is_binary(path) do
    case File.stat(path) do
      {:ok, %File.Stat{size: 0}} ->
        invalid("Choose a Wappalyzer CSV export to import.")

      {:ok, %File.Stat{size: size}} when size > @max_bytes ->
        invalid("Choose an export of 512 KB or less.")

      {:ok, _stat} ->
        read_text(path)

      {:error, _reason} ->
        invalid("Choose a Wappalyzer CSV export to import.")
    end
  end

  defp read_text(path) do
    case File.read(path) do
      {:ok, text} -> if String.valid?(text), do: {:ok, text}, else: unreadable()
      {:error, _reason} -> unreadable()
    end
  end

  defp parse(csv) do
    case WappalyzerExport.parse(csv) do
      {:ok, export} -> {:ok, export}
      {:error, :unreadable} -> unreadable()
    end
  end

  defp entries(export) do
    category_ids = Map.new(TechnologyCatalogue.impl().list_categories(), &{&1.slug, &1.id})

    export.entries
    |> Enum.flat_map(fn {category_slug, names} ->
      case Map.get(category_ids, category_slug) do
        nil -> []
        category_id -> named_entries(names, category_id)
      end
    end)
    |> Enum.uniq_by(&{&1.slug, &1.category_id})
    |> Enum.take(@max_names)
  end

  defp named_entries(names, category_id) do
    names
    |> Enum.map(&FormInput.clean_line/1)
    |> Enum.filter(&(&1 != "" and FormInput.code_point_count(&1) <= @name_max_length))
    |> Enum.map(&%{name: &1, slug: TechnologySlug.from_name(&1), category_id: category_id})
  end

  defp unreadable do
    invalid(
      "That file does not read as a Wappalyzer CSV export. Export the site again and choose the CSV file."
    )
  end

  defp invalid(message), do: {:error, {:invalid, [export: message]}}
end
