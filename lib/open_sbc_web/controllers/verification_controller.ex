defmodule OpenSbcWeb.VerificationController do
  use OpenSbcWeb, :controller

  alias OpenSbc.Verification.Application.{RunVerificationCheck, ShowVerification}

  def show(conn, %{"slug" => slug}) do
    case ShowVerification.call(conn.assigns.viewer, slug) do
      {:ok, page} ->
        conn
        |> put_page(page_title: "Verify #{page.sandbox.name}")
        |> render(:show, page: page)

      {:error, :not_found} ->
        not_found(conn)

      {:error, :forbidden} ->
        forbidden(conn)
    end
  end

  def check(conn, %{"slug" => slug}) do
    case RunVerificationCheck.call(conn.assigns.viewer, slug) do
      {:ok, %{passed: true}} ->
        back(conn, slug, :info, "Domain verified. Your sandbox now shows the Verified badge.")

      {:ok, %{passed: false}} ->
        back(conn, slug, :error, "We could not verify the domain. The reasons are listed below.")

      {:error, :rate_limited} ->
        back(conn, slug, :error, "Too many checks. Wait 15 minutes and try again.")

      {:error, :no_website} ->
        back(conn, slug, :error, "Add a website address to the listing before you verify it.")

      {:error, :private_host} ->
        back(conn, slug, :error, "Use a public domain name for the website address first.")

      {:error, :not_found} ->
        not_found(conn)

      {:error, :forbidden} ->
        forbidden(conn)
    end
  end

  defp back(conn, slug, kind, message) do
    conn
    |> put_flash(kind, message)
    |> redirect(to: ~p"/manage/#{slug}/verification")
  end
end
