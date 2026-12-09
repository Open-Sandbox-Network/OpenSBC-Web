defmodule OpenSbcWeb.EmbedHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.ReviewComponents, only: [count_label: 3, format_average: 1]

  alias OpenSbc.Input.Domain.Excerpt
  alias OpenSbc.Reviews.Domain.Review
  alias OpenSbcWeb.MediaUrls

  embed_templates "embed_html/*"

  @badge_label_width 58
  @badge_states %{
    up: {"up", 34, "#1d7a4d"},
    down: {"down", 46, "#b02e2e"},
    unknown: {"unknown", 64, "#6b6f76"}
  }

  @spec status_badge(:up | :down | :unknown) :: String.t()
  def status_badge(state) do
    {value, value_width, colour} = Map.get(@badge_states, state, @badge_states.unknown)
    width = @badge_label_width + value_width
    label_x = div(@badge_label_width, 2)
    value_x = @badge_label_width + div(value_width, 2)

    """
    <svg xmlns="http://www.w3.org/2000/svg" width="#{width}" height="20" role="img" aria-label="website: #{value}">\
    <title>website: #{value}</title>\
    <clipPath id="r"><rect width="#{width}" height="20" rx="4"/></clipPath>\
    <g clip-path="url(#r)">\
    <rect width="#{@badge_label_width}" height="20" fill="#2f343b"/>\
    <rect x="#{@badge_label_width}" width="#{value_width}" height="20" fill="#{colour}"/>\
    </g>\
    <g fill="#fff" text-anchor="middle" font-family="Manrope,Segoe UI,Helvetica,Arial,sans-serif" font-size="11" font-weight="600">\
    <text x="#{label_x}" y="14">website</text>\
    <text x="#{value_x}" y="14">#{value}</text>\
    </g>\
    </svg>\
    """
  end

  attr :title, :string, required: true
  attr :palette, :string, required: true
  slot :inner_block, required: true

  def embed_document(assigns) do
    ~H"""
    <!DOCTYPE html>
    <html lang="en-GB">
      <head>
        <meta charset="utf-8" />
        <meta name="viewport" content="width=device-width, initial-scale=1" />
        <meta name="robots" content="noindex" />
        <title>{@title}</title>
        <style>
          *, *::before, *::after { box-sizing: border-box; }
          html, body { margin: 0; }
          body { font: 14px/1.5 system-ui, -apple-system, "Segoe UI", Roboto, sans-serif; background: var(--bg); color: var(--ink); }
          body.light { color-scheme: light; --bg: #ffffff; --ink: #1a1c21; --muted: #555b67; --line: #e5e1d9; --accent: #2d6190; --star: #c98408; --star-off: #cdc8bd; }
          body.dark { color-scheme: dark; --bg: #1a1d22; --ink: #ebe9e4; --muted: #a8adb7; --line: #2a2e35; --accent: #8fbde2; --star: #f0b44c; --star-off: #3b4049; }
          a { color: var(--accent); }
          .widget { display: grid; gap: 14px; padding: 16px; }
          .head { display: flex; gap: 12px; align-items: center; }
          .logo { width: 44px; height: 44px; border-radius: 10px; object-fit: cover; flex-shrink: 0; }
          .name { color: var(--ink); font-size: 16px; font-weight: 700; text-decoration: none; }
          .name:hover { color: var(--accent); }
          .score { display: flex; flex-wrap: wrap; align-items: center; gap: 6px; margin: 2px 0 0; }
          .quiet { margin: 0; color: var(--muted); }
          .stars { display: inline-flex; gap: 1px; }
          .star { width: 13px; height: 13px; fill: var(--star-off); }
          .star.on { fill: var(--star); }
          .reviews { display: grid; gap: 12px; margin: 0; padding: 0; list-style: none; }
          .review { padding-top: 12px; border-top: 1px solid var(--line); }
          .meta { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; }
          .author { font-weight: 600; }
          .title { margin: 4px 0 0; font-weight: 650; overflow-wrap: anywhere; }
          .body { margin: 4px 0 0; color: var(--muted); overflow-wrap: anywhere; }
          .foot { padding-top: 12px; border-top: 1px solid var(--line); }
          .foot a { font-weight: 600; text-decoration: none; }
          .foot a:hover { text-decoration: underline; }
        </style>
      </head>
      <body class={@palette}>
        {render_slot(@inner_block)}
      </body>
    </html>
    """
  end

  attr :filled, :integer, required: true
  attr :label, :string, required: true

  def embed_stars(assigns) do
    ~H"""
    <span class="stars" role="img" aria-label={@label}>
      <svg
        :for={position <- 1..5}
        class={["star", position <= @filled && "on"]}
        viewBox="0 0 20 20"
        aria-hidden="true"
      >
        <path d="M10 1.5l2.6 5.3 5.9.9-4.3 4.1 1 5.8L10 14.9l-5.2 2.7 1-5.8L1.5 7.7l5.9-.9z" />
      </svg>
    </span>
    """
  end

  defp read_label(0), do: "Write the first review on OpenSBC"
  defp read_label(1), do: "Read 1 review on OpenSBC"
  defp read_label(count), do: "Read #{count} reviews on OpenSBC"
end
