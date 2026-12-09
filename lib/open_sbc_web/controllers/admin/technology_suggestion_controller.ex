defmodule OpenSbcWeb.Admin.TechnologySuggestionController do
  @moduledoc false

  use OpenSbcWeb, :controller

  import OpenSbcWeb.Admin.ControllerSupport

  alias OpenSbc.Technologies.Application.Admin.{
    ApproveTechnologySuggestion,
    DeclineTechnologySuggestion,
    ListTechnologySuggestions
  }

  def index(conn, params) do
    case ListTechnologySuggestions.call(
           conn.assigns.viewer,
           params["status"],
           page_number(params)
         ) do
      {:ok, result} ->
        conn
        |> put_page(page_title: "Technology suggestions")
        |> render(:index, result: result)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def decide(conn, %{"id" => id} = params) do
    viewer = conn.assigns.viewer
    to = return_to(params, ~p"/admin/technology-suggestions")

    case params["decision"] do
      "approved" ->
        icon_path = upload_path(params["icon"])
        result = ApproveTechnologySuggestion.call(viewer, id, params["category_id"], icon_path)
        finish(conn, result, to, "Suggestion approved and added to the sandbox.")

      "declined" ->
        result = DeclineTechnologySuggestion.call(viewer, id, params["decline_reason"])
        finish(conn, result, to, "Suggestion declined.")

      _other ->
        conn
        |> put_flash(:error, "Choose to approve or decline the suggestion.")
        |> redirect(to: to)
    end
  end
end
