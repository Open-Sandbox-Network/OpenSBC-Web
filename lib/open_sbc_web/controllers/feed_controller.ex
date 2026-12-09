defmodule OpenSbcWeb.FeedController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Community.Application.{ListFeedUpdates, ListSitemapEntries}
  alias OpenSbc.Records.Application.ListRecords
  alias OpenSbcWeb.FeedXML

  def updates(conn, _params) do
    body = FeedXML.updates(ListFeedUpdates.call(), OpenSbcWeb.Endpoint.url())
    send_xml(conn, "application/rss+xml", "public, max-age=900", body)
  end

  def records(conn, _params) do
    body = FeedXML.records(ListRecords.recent(50), OpenSbcWeb.Endpoint.url())
    send_xml(conn, "application/rss+xml", "public, max-age=900", body)
  end

  def sitemap(conn, _params) do
    body = FeedXML.sitemap(ListSitemapEntries.call(), OpenSbcWeb.Endpoint.url())
    send_xml(conn, "application/xml", "public, max-age=3600", body)
  end

  defp send_xml(conn, content_type, cache_control, body) do
    conn
    |> put_resp_content_type(content_type)
    |> put_resp_header("cache-control", cache_control)
    |> put_resp_header("x-content-type-options", "nosniff")
    |> send_resp(200, body)
  end
end
