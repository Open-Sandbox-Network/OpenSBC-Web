defmodule OpenSbcWeb.RecordTransferController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Records.Application.{AcceptTransfer, CloseTransfer, StartTransfer}

  def create(conn, %{"slug" => slug} = params) do
    case StartTransfer.call(
           conn.assigns.viewer,
           slug,
           Map.get(params, "transfer", %{}),
           DateTime.utc_now()
         ) do
      {:ok, token} ->
        redirect(conn, to: ~p"/records/sign/#{token}")

      {:error, {:invalid, [{_field, message} | _rest]}} ->
        back_to_manage(conn, slug, message)

      {:error, :already_pending} ->
        back_to_manage(conn, slug, "This sandbox already has a transfer waiting to be accepted.")

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  def accept(conn, %{"id" => id}) do
    case AcceptTransfer.call(conn.assigns.viewer, id, DateTime.utc_now()) do
      {:ok, token} -> redirect(conn, to: ~p"/records/sign/#{token}")
      {:error, :not_found} -> not_found(conn)
    end
  end

  def close(conn, %{"id" => id}) do
    case CloseTransfer.call(conn.assigns.viewer, id, DateTime.utc_now()) do
      {:ok, :declined, _transfer} ->
        conn
        |> put_flash(:info, "Transfer declined.")
        |> redirect(to: ~p"/manage")

      {:ok, :cancelled, transfer} ->
        conn
        |> put_flash(:info, "Transfer cancelled.")
        |> redirect(to: ~p"/manage/#{transfer.sandbox_slug}")

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp back_to_manage(conn, slug, message) do
    conn
    |> put_flash(:error, message)
    |> redirect(to: ~p"/manage/#{slug}")
  end
end
