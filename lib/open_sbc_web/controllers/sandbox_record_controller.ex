defmodule OpenSbcWeb.SandboxRecordController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbc.Records.Application.ListRecords

  def index(conn, %{"slug" => slug} = params) do
    with {:ok, sandbox} <- FetchSandboxSummary.call(slug, conn.assigns.viewer),
         {:ok, page} <-
           ListRecords.call(
             Map.merge(Map.take(params, ["type", "page"]), %{"sandbox" => sandbox.slug})
           ) do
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
    else
      {:error, :not_found} -> not_found(conn)
    end
  end
end
