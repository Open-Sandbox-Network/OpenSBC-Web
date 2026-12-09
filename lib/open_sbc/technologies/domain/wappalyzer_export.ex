defmodule OpenSbc.Technologies.Domain.WappalyzerExport do
  @moduledoc false

  @category_slugs %{
    "Web servers" => "backend",
    "Programming languages" => "backend",
    "Web frameworks" => "web-framework",
    "JavaScript frameworks" => "frontend",
    "UI frameworks" => "ui",
    "JavaScript libraries" => "libraries-utilities",
    "JavaScript graphics" => "libraries-utilities",
    "Font scripts" => "libraries-utilities",
    "Miscellaneous" => "libraries-utilities",
    "Databases" => "database",
    "Analytics" => "analytics",
    "Security" => "security",
    "CDN" => "cdn-delivery",
    "Payment processors" => "payments",
    "Authentication" => "authentication",
    "Containers" => "tooling",
    "CI" => "tooling",
    "Issue trackers" => "tooling",
    "PaaS" => "hosting",
    "IaaS" => "hosting",
    "Hosting panels" => "hosting",
    "RUM" => "monitoring"
  }

  @byte_order_mark <<0xFEFF::utf8>>

  @type t :: %{url: String.t(), entries: [{category_slug :: String.t(), [String.t()]}]}

  @spec parse(String.t()) :: {:ok, t()} | {:error, :unreadable}
  def parse(csv) when is_binary(csv) do
    case csv |> String.replace_prefix(@byte_order_mark, "") |> take_records(2, []) do
      [header, row] -> build(Enum.map(header, &String.trim/1), row)
      _too_few -> {:error, :unreadable}
    end
  end

  defp build(header, row) do
    case Enum.find_index(header, &(&1 == "URL")) do
      nil ->
        {:error, :unreadable}

      url_index ->
        entries =
          header
          |> Enum.with_index()
          |> Enum.filter(fn {column, _index} -> Map.has_key?(@category_slugs, column) end)
          |> Enum.map(fn {column, index} ->
            {Map.fetch!(@category_slugs, column), split_names(Enum.at(row, index, ""))}
          end)
          |> Enum.reject(fn {_slug, names} -> names == [] end)

        {:ok, %{url: row |> Enum.at(url_index, "") |> String.trim(), entries: entries}}
    end
  end

  defp split_names(cell) do
    cell |> String.split(";") |> Enum.map(&String.trim/1) |> Enum.reject(&(&1 == ""))
  end

  defp take_records(_text, 0, records), do: Enum.reverse(records)
  defp take_records("", _wanted, records), do: Enum.reverse(records)

  defp take_records(text, wanted, records) do
    {fields, rest} = read_record(text, [], [], false)

    if Enum.all?(fields, &(String.trim(&1) == "")),
      do: take_records(rest, wanted, records),
      else: take_records(rest, wanted - 1, [fields | records])
  end

  defp read_record(<<?", ?", rest::binary>>, fields, field, true),
    do: read_record(rest, fields, [field, ?"], true)

  defp read_record(<<?", rest::binary>>, fields, field, true),
    do: read_record(rest, fields, field, false)

  defp read_record(<<byte, rest::binary>>, fields, field, true),
    do: read_record(rest, fields, [field, byte], true)

  defp read_record(<<?", rest::binary>>, fields, field, false),
    do: read_record(rest, fields, field, true)

  defp read_record(<<?,, rest::binary>>, fields, field, false),
    do: read_record(rest, [IO.iodata_to_binary(field) | fields], [], false)

  defp read_record(<<?\r, ?\n, rest::binary>>, fields, field, false),
    do: {finish(fields, field), rest}

  defp read_record(<<?\n, rest::binary>>, fields, field, false),
    do: {finish(fields, field), rest}

  defp read_record(<<byte, rest::binary>>, fields, field, false),
    do: read_record(rest, fields, [field, byte], false)

  defp read_record(<<>>, fields, field, _quoted), do: {finish(fields, field), ""}

  defp finish(fields, field), do: Enum.reverse([IO.iodata_to_binary(field) | fields])
end
