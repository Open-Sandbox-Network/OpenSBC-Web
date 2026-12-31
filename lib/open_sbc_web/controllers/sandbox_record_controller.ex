defmodule OpenSbcWeb.SandboxRecordController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbc.Records.Application.ListRecords

  def index(conn, %{"slug" => slug} = params) do
    query = Map.take(params, ["q", "type", "sort", "page"])

    case FetchSandboxSummary.call(slug, conn.assigns.viewer) do
      {:ok, sandbox} -> live_sandbox(conn, sandbox, query)
      {:error, :not_found} -> deleted_sandbox(conn, slug, query)
    end
  end

  defp live_sandbox(conn, sandbox, query) do
    case ListRecords.call(Map.put(query, "sandbox", sandbox.slug)) do
      {:ok, page} ->
        conn
        |> put_page(
          page_title: "Records · #{sandbox.name}",
          page_description: "The signed history of #{sandbox.name}.",
          section: :index,
          canonical_path: ~p"/sandboxes/#{sandbox.slug}/records"
        )
        |> render(:index,
          sandbox: sandbox,
          page: page,
          can_manage: SandboxSummary.can_manage?(sandbox)
        )

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp deleted_sandbox(conn, slug, query) do
    case ListRecords.call(Map.put(query, "sandbox", slug)) do
      {:ok, %{sandbox: %{deleted: true} = sandbox} = page} ->
        conn
        |> put_page(
          page_title: "Records · #{sandbox.name}",
          page_description: "The signed history of #{sandbox.name}.",
          section: :records,
          canonical_path: ~p"/sandboxes/#{sandbox.slug}/records"
        )
        |> render(:deleted, sandbox: sandbox, page: page)

      _missing ->
        not_found(conn)
    end
  end
end
