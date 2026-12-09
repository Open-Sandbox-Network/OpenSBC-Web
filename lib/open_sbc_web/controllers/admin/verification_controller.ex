defmodule OpenSbcWeb.Admin.VerificationController do
  @moduledoc false

  use OpenSbcWeb, :controller

  import OpenSbcWeb.Admin.ControllerSupport

  alias OpenSbc.Verification.Application.Admin.{ListVerifications, RevokeVerification}

  def index(conn, _params) do
    case ListVerifications.call(conn.assigns.viewer) do
      {:ok, rows} ->
        conn
        |> put_page(page_title: "Verifications")
        |> render(:index, rows: rows)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def revoke(conn, %{"sandbox_id" => sandbox_id} = params) do
    result = RevokeVerification.call(conn.assigns.viewer, sandbox_id)

    finish(
      conn,
      result,
      return_to(params, ~p"/admin/verifications"),
      &"Verification revoked for #{&1}. The owner can verify again with a new code."
    )
  end
end
