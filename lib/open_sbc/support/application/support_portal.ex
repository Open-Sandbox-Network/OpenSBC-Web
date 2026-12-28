defmodule OpenSbc.Support.Application.SupportPortal do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Site.Application.HealthProbe
  alias OpenSbc.Protection.Application.CheckRate
  alias OpenSbc.Support.Application.SupportRepository
  alias OpenSbc.Support.Domain.{IssueDiagnosis, TicketInput}

  @public_search_limit 30
  @staff_queue_page_size 50
  @diagnostic_limit 20

  def search_public(query) when is_binary(query) do
    query = query |> String.trim() |> String.slice(0, 100)
    {:ok, SupportRepository.impl().search_public(query, @public_search_limit)}
  end

  def create_ticket(%Viewer{} = viewer, params) do
    with :ok <-
           CheckRate.call(
             "support-ticket",
             Integer.to_string(viewer.id),
             5,
             3600
           ),
         {:ok, fields} <- TicketInput.ticket(params) do
      repository = SupportRepository.impl()
      consent? = fields.diagnostics_consent
      if consent?, do: repository.set_diagnostic_consent(viewer.id, true)

      diagnostics =
        if consent?,
          do: repository.recent_diagnostics(viewer.id, @diagnostic_limit),
          else: []

      summary =
        IssueDiagnosis.analyze(
          fields.description,
          diagnostics,
          HealthProbe.impl().database_reachable?()
        )

      repository.create(
        Map.merge(fields, %{
          user_id: viewer.id,
          diagnostic_summary: summary
        })
      )
    end
  end

  def create_ticket(_viewer, _params), do: {:error, :forbidden}

  def set_diagnostic_consent(%Viewer{} = viewer, enabled?) when is_boolean(enabled?) do
    SupportRepository.impl().set_diagnostic_consent(viewer.id, enabled?)
    :ok
  end

  def diagnostic_consent?(%Viewer{} = viewer),
    do: SupportRepository.impl().diagnostic_consent?(viewer.id)

  def diagnostic_consent?(_viewer), do: false

  def show_ticket(id, viewer) do
    with {:ok, ticket_id} <- parse_id(id),
         {:ok, ticket} <- SupportRepository.impl().fetch(ticket_id),
         true <- can_view?(ticket, viewer) || {:error, :not_found} do
      public_only? = not Viewer.support?(viewer) and not owner?(ticket, viewer)
      can_view_diagnostics? = not public_only?
      is_owner? = owner?(ticket, viewer)

      ticket =
        if can_view_diagnostics?,
          do: ticket,
          else: Map.drop(ticket, [:user_id, :diagnostic_summary, :account_access_granted_at])

      {:ok,
       %{
         ticket: ticket,
         replies: SupportRepository.impl().replies(ticket_id, public_only?),
         can_reply: is_owner? or Viewer.support?(viewer),
         can_manage: Viewer.staff?(viewer),
         can_grant_account_access:
           is_owner? and ticket.status == "open" and
             SupportRepository.impl().sandbox_owner?(viewer.id),
         can_revoke_account_access:
           is_owner? and not is_nil(Map.get(ticket, :account_access_granted_at)),
         can_view_account:
           Viewer.support?(viewer) and ticket.status == "open" and
             not is_nil(Map.get(ticket, :account_access_granted_at)),
         account_access_events:
           if(is_owner?,
             do: SupportRepository.impl().account_access_events(ticket_id, viewer.id),
             else: []
           )
       }}
    end
  end

  def my_tickets(%Viewer{} = viewer), do: {:ok, SupportRepository.impl().list_for_user(viewer.id)}
  def my_tickets(_viewer), do: {:ok, []}

  def staff_queue(viewer, status \\ "open", page \\ 1)

  def staff_queue(%Viewer{} = viewer, status, page)
      when status in ["open", "resolved"] and is_integer(page) and page > 0 do
    if Viewer.support?(viewer) do
      tickets =
        SupportRepository.impl().list_status(
          status,
          @staff_queue_page_size + 1,
          (page - 1) * @staff_queue_page_size
        )

      tickets =
        if Viewer.staff?(viewer),
          do: tickets,
          else: Enum.map(tickets, &Map.drop(&1, [:username, :user_id, :diagnostic_summary]))

      {:ok, tickets}
    else
      {:error, :forbidden}
    end
  end

  def staff_queue(_viewer, status, page)
      when status in ["open", "resolved"] and is_integer(page) and page > 0,
      do: {:error, :forbidden}

  def staff_queue(_viewer, _status, _page), do: {:error, :invalid_status}

  def reply(id, %Viewer{} = viewer, params) do
    with {:ok, ticket_id} <- parse_id(id),
         {:ok, ticket} <- SupportRepository.impl().fetch(ticket_id),
         true <- (owner?(ticket, viewer) or Viewer.support?(viewer)) || {:error, :not_found},
         {:ok, body} <- TicketInput.reply(params) do
      SupportRepository.impl().add_reply(%{
        ticket_id: ticket_id,
        user_id: viewer.id,
        body: body,
        public: true
      })
    end
  end

  def set_status(id, %Viewer{} = viewer, status) when status in ["open", "resolved"] do
    with true <- Viewer.staff?(viewer) || {:error, :forbidden},
         {:ok, ticket_id} <- parse_id(id) do
      SupportRepository.impl().set_status(ticket_id, status)
    end
  end

  def set_status(_id, _viewer, _status), do: {:error, :invalid_status}

  def set_account_consent(id, %Viewer{} = viewer, enabled) when is_boolean(enabled) do
    with {:ok, ticket_id} <- parse_id(id) do
      SupportRepository.impl().set_account_consent(ticket_id, viewer.id, enabled)
    end
  end

  def set_account_consent(_id, _viewer, _enabled), do: {:error, :forbidden}

  def account_snapshot(id, %Viewer{} = viewer) do
    with true <- Viewer.support?(viewer) || {:error, :forbidden},
         {:ok, ticket_id} <- parse_id(id) do
      SupportRepository.impl().account_snapshot(ticket_id, viewer.id)
    end
  end

  def account_snapshot(_id, _viewer), do: {:error, :forbidden}

  defp can_view?(%{public: true}, _viewer), do: true

  defp can_view?(ticket, %Viewer{} = viewer),
    do: owner?(ticket, viewer) or Viewer.support?(viewer)

  defp can_view?(_ticket, _viewer), do: false

  defp owner?(%{user_id: user_id}, %Viewer{id: user_id}), do: true
  defp owner?(_ticket, _viewer), do: false

  defp parse_id(id) when is_integer(id) and id > 0, do: {:ok, id}

  defp parse_id(id) when is_binary(id) do
    case Integer.parse(id) do
      {value, ""} when value > 0 -> {:ok, value}
      _other -> {:error, :not_found}
    end
  end

  defp parse_id(_id), do: {:error, :not_found}
end
