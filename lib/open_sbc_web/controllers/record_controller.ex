defmodule OpenSbcWeb.RecordController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Records.Application.{ExportChain, FetchSigningKey, ListRecords, ShowRecord}
  alias OpenSbcWeb.RecordJSON

  def index(conn, %{"sandbox" => slug} = params) when is_binary(slug) and slug != "" do
    query = Map.take(params, ["q", "type", "sort", "page"])
    path = ~p"/sandboxes/#{slug}/records"
    redirect(conn, to: if(query == %{}, do: path, else: path <> "?" <> URI.encode_query(query)))
  end

  def index(conn, params) do
    case ListRecords.call(Map.delete(params, "sandbox")) do
      {:ok, page} ->
        conn
        |> put_page(
          page_title: "Records",
          page_description:
            "Signed statements, ownership transfers, shutdowns and deletions of sandboxes.",
          section: :records,
          canonical_path: ~p"/records"
        )
        |> render(:index, page: page)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  def show(conn, %{"id" => id}) do
    case ShowRecord.call(id) do
      {:ok, record} ->
        conn
        |> put_page(
          page_title: "#{record.entry.title} · Records",
          page_description: "#{record.entry.sandbox_name} on OpenSBC Records.",
          canonical_path: ~p"/records/#{record.entry.id}"
        )
        |> render(:show, record: record)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  def key(conn, _params) do
    send_json(conn, "public, max-age=3600", RecordJSON.key(FetchSigningKey.call()))
  end

  def chain(conn, %{"slug" => slug}) do
    case ExportChain.call(slug) do
      {:ok, export} ->
        send_json(conn, "public, max-age=60", RecordJSON.chain(export))

      {:error, :not_found} ->
        conn
        |> put_resp_content_type("application/json")
        |> send_resp(404, JSON.encode!(%{error: "No published sandbox has that name."}))
    end
  end

  defp send_json(conn, cache_control, body) do
    conn
    |> put_resp_content_type("application/json")
    |> put_resp_header("cache-control", cache_control)
    |> put_resp_header("access-control-allow-origin", "*")
    |> put_resp_header("x-content-type-options", "nosniff")
    |> send_resp(200, JSON.encode!(body))
  end
end
