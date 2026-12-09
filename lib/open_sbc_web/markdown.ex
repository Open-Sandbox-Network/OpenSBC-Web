defmodule OpenSbcWeb.Markdown do
  @moduledoc false

  @options [
    extension: [
      strikethrough: true,
      autolink: true,
      table: true,
      tasklist: true
    ],
    parse: [smart: true],
    render: [escape: true, hardbreaks: true],
    sanitize: MDEx.Document.default_sanitize_options()
  ]

  @heading_tag ~r{<(/?)h([1-6])(?=[\s>])}

  @spec to_html(String.t() | nil) :: Phoenix.HTML.safe()
  def to_html(nil), do: {:safe, ""}
  def to_html(""), do: {:safe, ""}

  def to_html(markdown) when is_binary(markdown) do
    case MDEx.to_html(markdown, @options) do
      {:ok, html} -> {:safe, demote_headings(html)}
      {:error, _reason} -> Phoenix.HTML.html_escape(markdown)
    end
  end

  defp demote_headings(html) do
    Regex.replace(@heading_tag, html, fn _match, slash, level ->
      "<#{slash}h#{min(String.to_integer(level) + 2, 6)}"
    end)
  end
end
