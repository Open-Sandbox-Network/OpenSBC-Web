defmodule OpenSbcWeb.SuggestionController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Community.Application.{ListSandboxSuggestions, SubmitSuggestion}
  alias OpenSbc.Protection.Application.VerifyHuman
  alias OpenSbcWeb.ClientAddress

  def index(conn, %{"slug" => slug} = params) do
    render_index(conn, slug, page_number(params), form_for(%{}, "suggestion"), 200)
  end

  def create(conn, %{"slug" => slug} = params) do
    suggestion_params = nested_params(params, "suggestion")

    with :ok <- verify_human(conn, params),
         {:ok, submitted} <- SubmitSuggestion.call(slug, conn.assigns.viewer, suggestion_params) do
      conn
      |> put_flash(:info, "Suggestion sent. Staff will review it.")
      |> redirect(to: ~p"/sandboxes/#{submitted.sandbox.slug}/suggestions")
    else
      {:error, {:invalid, errors}} ->
        render_index(conn, slug, 1, form_for(suggestion_params, "suggestion", errors), 422)

      {:error, {:human_check, message}} ->
        conn
        |> put_flash(:error, message)
        |> render_index(slug, 1, form_for(suggestion_params, "suggestion"), 422)

      {:error, :rate_limited} ->
        conn
        |> put_flash(
          :error,
          "You have sent several suggestions in the last hour. Wait a while and try again."
        )
        |> render_index(slug, 1, form_for(suggestion_params, "suggestion"), 429)

      {:error, :forbidden} ->
        conn
        |> put_flash(:error, "Your account cannot post suggestions.")
        |> redirect(to: ~p"/sandboxes/#{slug}/suggestions")

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp render_index(conn, slug, page, form, status) do
    case ListSandboxSuggestions.call(slug, conn.assigns.viewer, page) do
      {:ok, listing} ->
        path = ~p"/sandboxes/#{listing.sandbox.slug}/suggestions"

        conn
        |> put_status(status)
        |> assign(:captcha, listing.can_suggest)
        |> put_page(
          page_title: "Suggestions for #{listing.sandbox.name}",
          page_description: "Suggested corrections for #{listing.sandbox.name}.",
          section: :index,
          canonical_path: if(page == 1, do: path)
        )
        |> render(:index, Map.merge(listing, %{page: page, form: form}))

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp verify_human(conn, params) do
    token =
      case params["cf-turnstile-response"] do
        value when is_binary(value) -> value
        _missing -> nil
      end

    case VerifyHuman.call(token, ClientAddress.ip(conn)) do
      :ok ->
        :ok

      {:error, :unavailable} ->
        {:error, {:human_check, "We could not confirm you are human. Try again in a moment."}}

      {:error, _failed} ->
        {:error, {:human_check, "Confirm you are human, then send your suggestion again."}}
    end
  end

  defp nested_params(params, key) do
    case params[key] do
      nested when is_map(nested) and not is_struct(nested) -> nested
      _missing -> %{}
    end
  end
end
