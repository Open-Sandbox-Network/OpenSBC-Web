defmodule OpenSbc.Input.Domain.HtmlText do
  @moduledoc false

  @hidden ~r{<(script|style|noscript|template|svg|iframe|head|object)\b[^>]*>.*?</\1\s*>}is
  @comment ~r{<!--.*?-->}s
  @chrome ~r{<(nav|header|footer)\b[^>]*>.*?</\1\s*>}is
  @main ~r{<(main|article)\b[^>]*>(.*)</\1\s*>}is
  @title ~r{<title\b[^>]*>(.*?)</title\s*>}is
  @block ~r{</?(p|div|section|article|main|li|ul|ol|h[1-6]|tr|table|blockquote|pre|dt|dd|dl|br|hr)\b[^>]*>}i
  @tag ~r{<[^>]+>}
  @named_entities %{
    "amp" => "&",
    "lt" => "<",
    "gt" => ">",
    "quot" => "\"",
    "apos" => "'",
    "nbsp" => " ",
    "ndash" => "-",
    "mdash" => "-",
    "hellip" => "...",
    "rsquo" => "'",
    "lsquo" => "'",
    "rdquo" => "\"",
    "ldquo" => "\"",
    "copy" => "©",
    "reg" => "®",
    "trade" => "™"
  }

  @spec title(String.t()) :: String.t()
  def title(html) do
    case Regex.run(@title, html, capture: :all_but_first) do
      [title] -> title |> String.replace(@tag, "") |> decode() |> collapse()
      _missing -> ""
    end
  end

  @spec visible(String.t()) :: String.t()
  def visible(html), do: html |> strip_hidden() |> to_text()

  @spec main_content(String.t()) :: String.t()
  def main_content(html) do
    cleaned = strip_hidden(html)

    case Regex.run(@main, cleaned, capture: :all_but_first) do
      [_tag, inner] -> to_text(inner)
      _none -> cleaned |> String.replace(@chrome, "\n") |> to_text()
    end
  end

  defp strip_hidden(html),
    do: html |> String.replace(@comment, "") |> String.replace(@hidden, " ")

  defp to_text(html) do
    html
    |> String.replace(@block, "\n")
    |> String.replace(@tag, " ")
    |> decode()
    |> String.split("\n")
    |> Enum.map(&collapse/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.join("\n")
  end

  defp collapse(line), do: line |> String.replace(~r/[ \t\r\f\v\x{00A0}]+/u, " ") |> String.trim()

  defp decode(text) do
    Regex.replace(~r/&(#x[0-9a-f]+|#[0-9]+|[a-z]+);/i, text, fn whole, entity ->
      case entity do
        "#x" <> hex -> code_point(Integer.parse(hex, 16), whole)
        "#X" <> hex -> code_point(Integer.parse(hex, 16), whole)
        "#" <> decimal -> code_point(Integer.parse(decimal), whole)
        name -> Map.get(@named_entities, String.downcase(name), whole)
      end
    end)
  end

  defp code_point({value, ""}, _whole)
       when value in 0x20..0x10FFFF and value not in 0xD800..0xDFFF,
       do: <<value::utf8>>

  defp code_point(_invalid, whole), do: whole
end
