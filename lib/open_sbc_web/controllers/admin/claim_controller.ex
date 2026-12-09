defmodule OpenSbcWeb.Admin.ClaimController do
  @moduledoc false

  use OpenSbcWeb, :controller

  import OpenSbcWeb.Admin.ControllerSupport

  alias OpenSbc.Directory.Application.Admin.{DecideClaim, ListClaims}

  def index(conn, params) do
    case ListClaims.call(conn.assigns.viewer, params["status"], page_number(params)) do
      {:ok, result} ->
        conn
        |> put_page(page_title: "Claims")
        |> render(:index, result: result)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def decide(conn, %{"id" => id} = params) do
    result = DecideClaim.call(conn.assigns.viewer, id, params["decision"])
    finish(conn, result, return_to(params, ~p"/admin/claims"), &decision_message/1)
  end

  defp decision_message(:approved), do: "Claim approved. The person now owns the sandbox."
  defp decision_message(:rejected), do: "Claim rejected."
end
