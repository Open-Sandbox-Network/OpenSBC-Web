defmodule OpenSbcWeb.SandboxPolicyController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbc.Policies.Application.{ComparePolicyVersions, ShowPolicies}
  alias OpenSbc.Policies.Domain.PolicyKind

  def index(conn, %{"slug" => slug}) do
    case FetchSandboxSummary.call(slug, conn.assigns.viewer) do
      {:ok, sandbox} ->
        conn
        |> put_page(
          page_title: "Policies · #{sandbox.name}",
          page_description: "Snapshots of the terms and privacy policy of #{sandbox.name}.",
          section: :index,
          canonical_path: ~p"/sandboxes/#{sandbox.slug}/policies"
        )
        |> render(:index,
          sandbox: sandbox,
          policies: ShowPolicies.call(sandbox.id),
          can_manage: SandboxSummary.can_manage?(sandbox)
        )

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  def compare(conn, %{"slug" => slug, "kind" => kind} = params) do
    with {:ok, sandbox} <- FetchSandboxSummary.call(slug, conn.assigns.viewer),
         {:ok, comparison} <-
           ComparePolicyVersions.call(sandbox.id, kind, params["from"], params["to"]) do
      label = PolicyKind.label(comparison.kind)

      conn
      |> put_page(
        page_title: "#{label} changes · #{sandbox.name}",
        page_description: "What changed in the #{String.downcase(label)} of #{sandbox.name}.",
        section: :index
      )
      |> render(:compare, sandbox: sandbox, comparison: comparison)
    else
      {:error, :not_found} -> not_found(conn)
    end
  end
end
