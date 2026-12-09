defmodule OpenSbcWeb.Admin.SuggestionController do
  @moduledoc false

  use OpenSbcWeb, :controller

  import OpenSbcWeb.Admin.ControllerSupport

  alias OpenSbc.Community.Application.Admin.{DecideSandboxSuggestion, ListSandboxSuggestions}

  def index(conn, params) do
    case ListSandboxSuggestions.call(conn.assigns.viewer, params, page_number(params)) do
      {:ok, result} ->
        conn
        |> put_page(page_title: "Suggestions")
        |> render(:index, result: result, filter_params: filter_params(result))

      {:error, reason} ->
        refuse(conn, reason)
    end
  end

  def decide(conn, %{"id" => id} = params) do
    result = DecideSandboxSuggestion.call(conn.assigns.viewer, id, params["decision"])
    finish(conn, result, return_to(params, ~p"/admin/suggestions"), &decision_message/1)
  end

  defp filter_params(result) do
    [{"status", result.status, "pending"}, {"q", result.query, ""}]
    |> Enum.reject(fn {_key, value, default} -> value == default end)
    |> Map.new(fn {key, value, _default} -> {key, value} end)
  end

  defp decision_message("approved"), do: "Suggestion approved."
  defp decision_message(_status), do: "Suggestion declined."
end
