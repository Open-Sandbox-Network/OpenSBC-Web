defmodule OpenSbcWeb.SupportController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Input.Domain.Text
  alias OpenSbc.Support.Application.SupportPortal

  plug(:require_portal_available when action in [:new, :create])

  def index(conn, params) do
    available? = portal_available?(conn)

    with true <- available? or not is_nil(conn.assigns.viewer),
         {:ok, query} <- Text.fetch(params, "q") do
      {:ok, public_tickets} =
        if available?, do: SupportPortal.search_public(query), else: {:ok, []}

      {:ok, my_tickets} = SupportPortal.my_tickets(conn.assigns.viewer)

      conn
      |> put_page(
        page_title: "Support",
        page_description: "Get help and search public support tickets."
      )
      |> render(:index,
        query: query,
        public_tickets: public_tickets,
        my_tickets: my_tickets,
        portal_available: available?,
        diagnostics_consent: SupportPortal.diagnostic_consent?(conn.assigns.viewer)
      )
    else
      false -> not_found(conn)
      :error -> not_found(conn)
    end
  end

  def new(conn, _params) do
    conn
    |> put_page(page_title: "Contact support")
    |> render(:new, form: form_for(%{}, "ticket"))
  end

  def create(conn, %{"ticket" => params}) when is_map(params) and not is_struct(params) do
    case SupportPortal.create_ticket(conn.assigns.viewer, params) do
      {:ok, id} ->
        conn
        |> put_flash(:info, "Your support ticket was created.")
        |> redirect(to: ~p"/support/tickets/#{id}")

      {:error, {:invalid, errors}} ->
        conn
        |> put_status(422)
        |> put_page(page_title: "Contact support")
        |> render(:new, form: form_for(redisplayable(params), "ticket", errors))

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :rate_limited} ->
        conn
        |> put_flash(
          :error,
          "You have opened several tickets recently. Please wait before creating another."
        )
        |> redirect(to: ~p"/support")

      {:error, _reason} ->
        conn
        |> put_flash(:error, "The ticket could not be saved.")
        |> redirect(to: ~p"/support")
    end
  end

  def create(conn, _params) do
    conn
    |> put_flash(:error, "Enter the ticket details.")
    |> redirect(to: ~p"/support/tickets/new")
  end

  def show(conn, %{"id" => id}) do
    case SupportPortal.show_ticket(id, conn.assigns.viewer) do
      {:ok, view} ->
        conn
        |> put_page(page_title: view.ticket.subject)
        |> render(:show, Map.put(view, :form, form_for(%{}, "reply")))

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  def reply(conn, %{"id" => id, "reply" => params})
      when is_map(params) and not is_struct(params) do
    case SupportPortal.reply(id, conn.assigns.viewer, params) do
      :ok ->
        conn
        |> put_flash(:info, "Reply added.")
        |> redirect(to: ~p"/support/tickets/#{id}")

      {:error, {:invalid, errors}} ->
        case SupportPortal.show_ticket(id, conn.assigns.viewer) do
          {:ok, view} ->
            conn
            |> put_status(422)
            |> put_page(page_title: view.ticket.subject)
            |> render(
              :show,
              Map.put(view, :form, form_for(redisplayable(params), "reply", errors))
            )

          _error ->
            not_found(conn)
        end

      {:error, :not_found} ->
        not_found(conn)

      {:error, _reason} ->
        conn
        |> put_flash(:error, "The reply could not be saved.")
        |> redirect(to: ~p"/support/tickets/#{id}")
    end
  end

  def reply(conn, _params), do: not_found(conn)

  def diagnostics_consent(conn, %{"enabled" => enabled}) do
    enabled? = enabled in ["true", "1", "on"]

    if enabled? and not portal_available?(conn) do
      not_found(conn)
    else
      case SupportPortal.set_diagnostic_consent(conn.assigns.viewer, enabled?) do
        :ok ->
          message =
            if enabled?,
              do: "Server-error diagnostics enabled. Only error status and page path are stored.",
              else: "Server-error diagnostics disabled and existing diagnostic events removed."

          conn
          |> put_flash(:info, message)
          |> redirect(to: ~p"/support")

        {:error, _reason} ->
          conn
          |> put_flash(:error, "Could not update diagnostic consent. Please try again.")
          |> redirect(to: ~p"/support")
      end
    end
  end

  def diagnostics_consent(conn, _params) do
    case SupportPortal.set_diagnostic_consent(conn.assigns.viewer, false) do
      :ok ->
        conn
        |> put_flash(:info, "Server-error diagnostics disabled and existing events removed.")
        |> redirect(to: ~p"/support")

      {:error, _reason} ->
        conn
        |> put_flash(:error, "Could not update diagnostic consent. Please try again.")
        |> redirect(to: ~p"/support")
    end
  end

  def account_consent(conn, %{"id" => id, "consent" => consent})
      when consent in ["grant", "revoke"] do
    case SupportPortal.set_account_consent(id, conn.assigns.viewer, consent == "grant") do
      :ok ->
        message =
          if consent == "grant",
            do: "Read-only account access granted for this ticket.",
            else: "Account access revoked."

        conn |> put_flash(:info, message) |> redirect(to: ~p"/support/tickets/#{id}")

      {:error, :not_owner} ->
        conn
        |> put_flash(:error, "Only an active sandbox owner can grant access on an open ticket.")
        |> redirect(to: ~p"/support/tickets/#{id}")

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  def account_consent(conn, _params), do: not_found(conn)

  def account(conn, %{"id" => id}) do
    case SupportPortal.account_snapshot(id, conn.assigns.viewer) do
      {:ok, account} ->
        conn
        |> put_resp_header("cache-control", "no-store")
        |> put_page(page_title: "Consented support account view")
        |> render(:account, account: account, ticket_id: id)

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  def staff_queue(conn, params) do
    status = Map.get(params, "status", "open")
    page = page_number(params)

    case SupportPortal.staff_queue(conn.assigns.viewer, status, page) do
      {:ok, tickets} ->
        conn
        |> put_page(page_title: "Support queue")
        |> render(:staff_queue,
          tickets: Enum.take(tickets, 50),
          status: status,
          page: page,
          has_next: length(tickets) > 50
        )

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :invalid_status} ->
        not_found(conn)
    end
  end

  def status(conn, %{"id" => id, "status" => status}) do
    case SupportPortal.set_status(id, conn.assigns.viewer, status) do
      :ok ->
        conn
        |> put_flash(:info, "Ticket status updated.")
        |> redirect(to: ~p"/support/tickets/#{id}")

      {:error, :forbidden} ->
        forbidden(conn)

      _error ->
        not_found(conn)
    end
  end

  defp require_portal_available(conn, _opts) do
    if portal_available?(conn) do
      conn
    else
      not_found(conn)
    end
  end

  defp portal_available?(conn),
    do: conn.assigns.support_portal_available or Viewer.support?(conn.assigns.viewer)
end
