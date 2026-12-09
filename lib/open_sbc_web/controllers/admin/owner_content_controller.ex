defmodule OpenSbcWeb.Admin.OwnerContentController do
  @moduledoc false

  use OpenSbcWeb, :controller

  import OpenSbcWeb.Admin.ControllerSupport, only: [refuse: 2]

  alias OpenSbc.Community.Application.Admin.ListOwnerContent
  alias OpenSbc.Reviews.Application.Admin.ListWrittenReviews

  def index(conn, params) do
    viewer = conn.assigns.viewer
    page = page_number(params)

    result =
      case params["view"] do
        "reviews" -> ListWrittenReviews.call(viewer, page)
        view -> ListOwnerContent.call(viewer, view, page)
      end

    case result do
      {:ok, content} ->
        conn
        |> put_page(page_title: "Content")
        |> render(:index, content: content)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end
end
