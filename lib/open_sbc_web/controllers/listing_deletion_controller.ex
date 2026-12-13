defmodule OpenSbcWeb.ListingDeletionController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Records.Application.DraftDeletion
  alias OpenSbcWeb.AccountComponents

  def new(conn, %{"slug" => slug}) do
    render_form(conn, slug, form_for(%{}, "deletion"), 200)
  end

  def create(conn, %{"slug" => slug} = params) do
    deletion_params = AccountComponents.form_params(params, "deletion")

    case DraftDeletion.call(conn.assigns.viewer, slug, deletion_params, DateTime.utc_now()) do
      {:ok, token} ->
        redirect(conn, to: ~p"/records/sign/#{token}")

      {:error, {:invalid, errors}} ->
        render_form(conn, slug, form_for(deletion_params, "deletion", errors), 422)

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp render_form(conn, slug, form, status) do
    case DraftDeletion.prepare(conn.assigns.viewer, slug, DateTime.utc_now()) do
      {:ok, view} ->
        conn
        |> put_status(status)
        |> put_page(page_title: "Delete #{view.sandbox.name}")
        |> render(:new, sandbox: view.sandbox, refusal: view.refusal, form: form)

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end
end
