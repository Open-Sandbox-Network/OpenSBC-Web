defmodule OpenSbcWeb.Admin.ReviewController do
  @moduledoc false

  use OpenSbcWeb, :controller

  import OpenSbcWeb.Admin.ControllerSupport, only: [finish: 4, return_to: 2]

  alias OpenSbc.Reviews.Application.Admin.{RemoveReview, SetReviewFeatured}

  def toggle_featured(conn, %{"id" => id} = params) do
    result = SetReviewFeatured.call(conn.assigns.viewer, id, params["featured"] == "true")

    finish(
      conn,
      result,
      return_to(params, ~p"/admin/owner-content?view=reviews"),
      &featured_message/1
    )
  end

  def delete(conn, %{"id" => id} = params) do
    result = RemoveReview.call(conn.assigns.viewer, id)
    back = local_path(params["return_to"], ~p"/admin/owner-content?view=reviews")
    finish(conn, result, back, fn _removed -> "Review removed." end)
  end

  defp featured_message(true), do: "Review featured."
  defp featured_message(false), do: "Review no longer featured."
end
