defmodule OpenSbcWeb.AccountDeletionController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Accounts.Application.DeleteAccount
  alias OpenSbcWeb.AccountComponents
  alias OpenSbcWeb.Plugs.Viewer

  def new(conn, _params), do: render_form(conn, form_for(%{}, "deletion"), nil, 200)

  def delete(conn, params) do
    form_params = AccountComponents.form_params(params, "deletion")
    client = AccountComponents.request_client(conn)

    case DeleteAccount.call(conn.assigns.viewer, form_params["password"], client) do
      :ok ->
        conn
        |> Viewer.sign_out()
        |> put_flash(:info, "Your account has been deleted.")
        |> redirect(to: ~p"/")

      {:error, :forbidden} ->
        conn
        |> put_flash(:error, "The owner account cannot be deleted.")
        |> redirect(to: ~p"/settings/account/delete")

      {:error, {:invalid, errors}} ->
        render_form(conn, form_for(%{"password" => ""}, "deletion", errors), nil, 422)

      {:error, :rate_limited} ->
        message = "Too many attempts. Wait a few minutes and try again."
        render_form(conn, form_for(%{"password" => ""}, "deletion"), message, 429)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp render_form(conn, form, error, status) do
    conn
    |> put_status(status)
    |> put_page(page_title: "Delete your account")
    |> render(:new, form: form, error: error)
  end
end
