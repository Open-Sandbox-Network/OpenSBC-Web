defmodule OpenSbc.Site.Domain.NewsPost do
  @moduledoc false

  @enforce_keys [:slug, :title, :published_on, :body]
  defstruct [:slug, :title, :summary, :published_on, :body]

  @type t :: %__MODULE__{
          slug: String.t(),
          title: String.t(),
          summary: String.t() | nil,
          published_on: Date.t(),
          body: String.t()
        }

  @spec parse(String.t(), String.t()) :: {:ok, t()} | {:error, String.t()}
  def parse(file_name, contents) when is_binary(file_name) and is_binary(contents) do
    with {:ok, published_on, slug} <- parse_file_name(file_name),
         {:ok, fields, body} <- split_front_matter(contents),
         {:ok, title} <- required_field(fields, "title") do
      {:ok,
       %__MODULE__{
         slug: slug,
         title: title,
         summary: optional_field(fields, "summary"),
         published_on: published_on,
         body: String.trim(body)
       }}
    end
  end

  @spec newest_first([t()]) :: [t()]
  def newest_first(posts) do
    Enum.sort_by(posts, &{Date.to_iso8601(&1.published_on), &1.slug}, :desc)
  end

  defp parse_file_name(file_name) do
    case Regex.run(~r/^(\d{4}-\d{2}-\d{2})-([a-z0-9]+(?:-[a-z0-9]+)*)\.md$/, file_name) do
      [_whole, date, slug] ->
        case Date.from_iso8601(date) do
          {:ok, published_on} -> {:ok, published_on, slug}
          {:error, _reason} -> {:error, "the date in the file name is not a real date"}
        end

      nil ->
        {:error, "the file name must look like YYYY-MM-DD-short-name.md"}
    end
  end

  defp split_front_matter(contents) do
    normalised =
      contents
      |> String.trim_leading(<<0xFEFF::utf8>>)
      |> String.replace(["\r\n", "\r"], "\n")

    case normalised do
      "---\n" <> rest ->
        case String.split(rest, "\n---\n", parts: 2) do
          [header, body] -> {:ok, parse_fields(header), body}
          [_header_only] -> {:error, "the front matter has no closing --- line"}
        end

      _no_front_matter ->
        {:error, "the file must start with a front matter block between --- lines"}
    end
  end

  defp parse_fields(header) do
    header
    |> String.split("\n")
    |> Enum.reduce(%{}, fn line, fields ->
      case String.split(line, ":", parts: 2) do
        [key, value] ->
          Map.put(
            fields,
            key |> String.trim() |> String.downcase(),
            strip_quotes(String.trim(value))
          )

        [_no_separator] ->
          fields
      end
    end)
  end

  defp strip_quotes(value) do
    cond do
      String.length(value) >= 2 and String.starts_with?(value, "\"") and
          String.ends_with?(value, "\"") ->
        String.slice(value, 1..-2//1)

      String.length(value) >= 2 and String.starts_with?(value, "'") and
          String.ends_with?(value, "'") ->
        String.slice(value, 1..-2//1)

      true ->
        value
    end
  end

  defp required_field(fields, key) do
    case optional_field(fields, key) do
      nil -> {:error, "the front matter needs a #{key}"}
      value -> {:ok, value}
    end
  end

  defp optional_field(fields, key) do
    case Map.get(fields, key) do
      value when is_binary(value) and value != "" -> value
      _missing -> nil
    end
  end
end
