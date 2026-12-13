defmodule OpenSbcWeb.FeedXML do
  @moduledoc false

  use OpenSbcWeb, :verified_routes

  @static_paths [
    "/",
    "/index",
    "/index/leaderboard",
    "/records",
    "/platform",
    "/community",
    "/news",
    "/technologies",
    "/jobs",
    "/people",
    "/terms",
    "/privacy"
  ]

  @spec updates([map()], String.t()) :: iodata()
  def updates(items, base_url) do
    [
      ~s(<?xml version="1.0" encoding="UTF-8"?>\n),
      ~s(<rss version="2.0" xmlns:atom="http://www.w3.org/2005/Atom" xmlns:dc="http://purl.org/dc/elements/1.1/">),
      "<channel>",
      element("title", "OpenSBC Index: sandbox updates"),
      element("link", base_url <> ~p"/index"),
      element("description", "Development updates from sandboxes listed in the OpenSBC Index."),
      element("language", "en-gb"),
      last_build_date(items),
      ~s(<atom:link href="),
      escape(base_url <> ~p"/updates.xml"),
      ~s(" rel="self" type="application/rss+xml"/>),
      Enum.map(items, &item(&1, base_url)),
      "</channel></rss>\n"
    ]
  end

  @spec records([OpenSbc.Records.Domain.Entry.t()], String.t()) :: iodata()
  def records(entries, base_url) do
    [
      ~s(<?xml version="1.0" encoding="UTF-8"?>\n),
      ~s(<rss version="2.0" xmlns:atom="http://www.w3.org/2005/Atom">),
      "<channel>",
      element("title", "OpenSBC Records"),
      element("link", base_url <> ~p"/records"),
      element(
        "description",
        "Signed statements, transfers, shutdowns and deletions of sandboxes."
      ),
      element("language", "en-gb"),
      case entries do
        [newest | _older] -> element("lastBuildDate", rfc822(newest.recorded_at))
        [] -> []
      end,
      ~s(<atom:link href="),
      escape(base_url <> ~p"/records.xml"),
      ~s(" rel="self" type="application/rss+xml"/>),
      Enum.map(entries, &record_item(&1, base_url)),
      "</channel></rss>\n"
    ]
  end

  defp record_item(entry, base_url) do
    [
      "<item>",
      element("title", entry.sandbox_name <> ": " <> entry.title),
      element("link", base_url <> ~p"/records/#{entry.id}"),
      ~s(<guid isPermaLink="false">opensbc-record-),
      entry.hash,
      "</guid>",
      element("pubDate", rfc822(entry.recorded_at)),
      element("category", OpenSbc.Records.Domain.Entry.label(entry.kind)),
      element("description", OpenSbc.Input.Domain.Excerpt.from_markdown(entry.body, 300)),
      "</item>"
    ]
  end

  @spec sitemap(map(), String.t()) :: iodata()
  def sitemap(entries, base_url) do
    locations =
      Enum.map(@static_paths, &{&1, nil}) ++
        Enum.flat_map(entries.sandboxes, &sandbox_locations/1) ++
        Enum.map(entries.technologies, fn technology ->
          {~p"/technologies/#{technology.slug}", technology.updated_at}
        end) ++
        Enum.map(entries.jobs, fn job -> {~p"/jobs/#{job.id}", job.updated_at} end) ++
        Enum.map(entries.news, fn post -> {~p"/news/#{post.slug}", post.published_on} end)

    [
      ~s(<?xml version="1.0" encoding="UTF-8"?>\n),
      ~s(<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">),
      Enum.map(locations, fn {path, modified} ->
        ["<url>", element("loc", base_url <> path), last_modified(modified), "</url>"]
      end),
      "</urlset>\n"
    ]
  end

  defp item(update, base_url) do
    [
      "<item>",
      element("title", update.title),
      element("link", base_url <> ~p"/sandboxes/#{update.sandbox_slug}/updates/#{update.id}"),
      ~s(<guid isPermaLink="false">opensbc-update-),
      Integer.to_string(update.id),
      "</guid>",
      element("pubDate", rfc822(update.published_at)),
      element("category", update.sandbox_name),
      element("description", update.summary),
      element("dc:creator", update.creator),
      "</item>"
    ]
  end

  defp sandbox_locations(sandbox) do
    overview = ~p"/sandboxes/#{sandbox.slug}"

    [
      {overview, sandbox.updated_at}
      | Enum.map(sandbox.tabs, fn tab -> {overview <> "/" <> Atom.to_string(tab), nil} end)
    ]
  end

  defp last_build_date([newest | _older]),
    do: element("lastBuildDate", rfc822(newest.published_at))

  defp last_build_date([]), do: []

  defp last_modified(nil), do: []

  defp last_modified(%DateTime{} = at),
    do: element("lastmod", at |> DateTime.to_date() |> Date.to_iso8601())

  defp last_modified(%Date{} = on), do: element("lastmod", Date.to_iso8601(on))

  defp rfc822(%DateTime{} = at), do: Calendar.strftime(at, "%a, %d %b %Y %H:%M:%S +0000")

  defp element(name, value), do: ["<", name, ">", escape(value), "</", name, ">"]

  defp escape(value) when is_binary(value) do
    value
    |> String.replace_invalid("")
    |> String.replace(
      ~r/[^\x{9}\x{A}\x{D}\x{20}-\x{D7FF}\x{E000}-\x{FFFD}\x{10000}-\x{10FFFF}]/u,
      ""
    )
    |> String.replace(["&", "<", ">", "\"", "'"], fn
      "&" -> "&amp;"
      "<" -> "&lt;"
      ">" -> "&gt;"
      "\"" -> "&quot;"
      "'" -> "&apos;"
    end)
  end
end
