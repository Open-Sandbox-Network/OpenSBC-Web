defmodule OpenSbc.Support.Infrastructure.EctoSupportRepository do
  @moduledoc false

  @behaviour OpenSbc.Support.Application.SupportRepository

  import Ecto.Query

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Directory.Infrastructure.{OwnerRecord, SandboxRecord}
  alias OpenSbc.Repo

  alias OpenSbc.Support.Infrastructure.{
    AccountAccessEventRecord,
    DiagnosticConsentRecord,
    DiagnosticEventRecord,
    ReplyRecord,
    TicketRecord
  }

  @impl true
  def search_public(query, limit) do
    term = "%" <> escape_like(String.downcase(query)) <> "%"

    from(t in TicketRecord,
      where:
        t.public and
          (fragment("lower(?) LIKE ? ESCAPE '\\'", t.subject, ^term) or
             fragment("lower(?) LIKE ? ESCAPE '\\'", t.description, ^term)),
      order_by: [desc: t.updated_at, desc: t.id],
      limit: ^limit,
      select: t
    )
    |> Repo.all()
    |> Enum.map(&ticket_summary/1)
    |> Enum.map(&Map.drop(&1, [:user_id, :diagnostic_summary, :account_access_granted_at]))
  end

  @impl true
  def create(attrs) do
    case Repo.insert(TicketRecord.changeset(%TicketRecord{}, attrs)) do
      {:ok, ticket} -> {:ok, ticket.id}
      {:error, changeset} -> {:error, changeset}
    end
  end

  @impl true
  def create_with_diagnostics(attrs, include_diagnostics?, diagnostic_limit, summary_for) do
    Repo.transact(
      fn ->
        diagnostics =
          if include_diagnostics? and diagnostic_consent?(attrs.user_id),
            do: recent_diagnostics(attrs.user_id, diagnostic_limit),
            else: []

        attrs = Map.put(attrs, :diagnostic_summary, summary_for.(diagnostics))

        case Repo.insert(TicketRecord.changeset(%TicketRecord{}, attrs)) do
          {:ok, ticket} -> {:ok, ticket.id}
          {:error, changeset} -> {:error, changeset}
        end
      end,
      mode: :immediate
    )
  end

  @impl true
  def fetch(id) do
    case Repo.get(TicketRecord, id) do
      nil -> {:error, :not_found}
      ticket -> {:ok, ticket_summary(ticket)}
    end
  end

  @impl true
  def list_for_user(user_id) do
    from(t in TicketRecord,
      where: t.user_id == ^user_id,
      order_by: [desc: t.updated_at, desc: t.id],
      select: t
    )
    |> Repo.all()
    |> Enum.map(&ticket_summary/1)
  end

  @impl true
  def list_status(status, limit, offset) do
    from(t in TicketRecord,
      join: u in UserRecord,
      on: u.id == t.user_id,
      where: t.status == ^status,
      order_by: [asc: t.inserted_at, asc: t.id],
      limit: ^limit,
      offset: ^offset,
      select: {t, u.username}
    )
    |> Repo.all()
    |> Enum.map(fn {ticket, username} -> Map.put(ticket_summary(ticket), :username, username) end)
  end

  @impl true
  def replies(ticket_id, public_only?) do
    query =
      from(r in ReplyRecord,
        join: u in UserRecord,
        on: u.id == r.user_id,
        where: r.ticket_id == ^ticket_id,
        order_by: [asc: r.inserted_at],
        select: %{
          body: r.body,
          inserted_at: r.inserted_at,
          author:
            fragment(
              "CASE WHEN ? IN ('admin', 'owner', 'support_agent') THEN 'Support' ELSE 'Requester' END",
              u.role
            )
        }
      )

    query =
      if public_only?,
        do: where(query, [r, _u], r.public),
        else: query

    Repo.all(query)
  end

  @impl true
  def add_reply(attrs) do
    reply_attrs =
      Map.take(attrs, [:ticket_id, :user_id, :body, :public])

    case Repo.insert(ReplyRecord.changeset(%ReplyRecord{}, reply_attrs)) do
      {:ok, _reply} ->
        Repo.update_all(from(t in TicketRecord, where: t.id == ^attrs.ticket_id),
          set: [updated_at: DateTime.utc_now(:second)]
        )

        :ok

      {:error, changeset} ->
        {:error, changeset}
    end
  end

  @impl true
  def set_status(id, status) do
    fields = [status: status, updated_at: DateTime.utc_now(:second)]

    fields =
      if status == "resolved",
        do: Keyword.put(fields, :account_access_granted_at, nil),
        else: fields

    case Repo.update_all(from(t in TicketRecord, where: t.id == ^id),
           set: fields
         ) do
      {0, _rows} -> {:error, :not_found}
      {_count, _rows} -> :ok
    end
  end

  @impl true
  def set_diagnostic_consent(user_id, enabled) do
    now = DateTime.utc_now(:second)

    Repo.transact(
      fn ->
        Repo.insert!(
          %DiagnosticConsentRecord{user_id: user_id, enabled: enabled, updated_at: now},
          on_conflict: [set: [enabled: enabled, updated_at: now]],
          conflict_target: [:user_id]
        )

        if not enabled do
          Repo.delete_all(from(e in DiagnosticEventRecord, where: e.user_id == ^user_id))

          Repo.update_all(
            from(t in TicketRecord, where: t.user_id == ^user_id),
            set: [diagnostic_summary: nil]
          )
        end

        {:ok, :ok}
      end,
      mode: :immediate
    )
    |> case do
      {:ok, :ok} -> :ok
      {:error, reason} -> {:error, reason}
    end
  end

  @impl true
  def diagnostic_consent?(user_id) do
    Repo.exists?(from(c in DiagnosticConsentRecord, where: c.user_id == ^user_id and c.enabled))
  end

  @impl true
  def record_server_error(user_id, path, status_code) when status_code >= 500 do
    case Repo.transact(
           fn ->
             if diagnostic_consent?(user_id) do
               now = DateTime.utc_now(:second)
               cutoff = DateTime.add(now, -30, :day)

               Repo.insert!(%DiagnosticEventRecord{
                 user_id: user_id,
                 path: String.slice(path, 0, 200),
                 status_code: status_code,
                 inserted_at: now
               })

               from(e in DiagnosticEventRecord,
                 where: e.user_id == ^user_id and e.inserted_at >= ^cutoff
               )
               |> order_by([e], desc: e.inserted_at, desc: e.id)
               |> limit(100)
               |> select([e], e.id)
               |> Repo.all()
               |> then(fn retained_ids ->
                 Repo.delete_all(
                   from(e in DiagnosticEventRecord,
                     where:
                       e.user_id == ^user_id and
                         (e.inserted_at < ^cutoff or e.id not in ^retained_ids)
                   )
                 )
               end)
             end

             {:ok, :ok}
           end,
           mode: :immediate
         ) do
      {:ok, :ok} -> :ok
      {:error, reason} -> {:error, reason}
    end
  end

  def record_server_error(_user_id, _path, _status_code), do: :ok

  @impl true
  def recent_diagnostics(user_id, limit) do
    cutoff = DateTime.add(DateTime.utc_now(:second), -30, :day)

    from(e in DiagnosticEventRecord,
      where: e.user_id == ^user_id and e.inserted_at >= ^cutoff,
      order_by: [desc: e.inserted_at, desc: e.id],
      limit: ^limit,
      select: %{path: e.path, status_code: e.status_code, inserted_at: e.inserted_at}
    )
    |> Repo.all()
  end

  @impl true
  def prune_diagnostics(cutoff) do
    {deleted, _rows} =
      Repo.delete_all(from(e in DiagnosticEventRecord, where: e.inserted_at < ^cutoff))

    deleted
  end

  @impl true
  def sandbox_owner?(user_id) do
    Repo.exists?(from(o in OwnerRecord, where: o.user_id == ^user_id and o.active))
  end

  @impl true
  def set_account_consent(ticket_id, user_id, enabled) do
    Repo.transact(
      fn ->
        ticket = Repo.get(TicketRecord, ticket_id)

        cond do
          is_nil(ticket) or ticket.user_id != user_id ->
            {:error, :not_found}

          enabled and (ticket.status != "open" or not sandbox_owner?(user_id)) ->
            {:error, :not_owner}

          true ->
            granted_at = if enabled, do: DateTime.utc_now(:second), else: nil

            ticket
            |> Ecto.Changeset.change(account_access_granted_at: granted_at)
            |> Repo.update!()

            {:ok, :updated}
        end
      end,
      mode: :immediate
    )
    |> case do
      {:ok, :updated} -> :ok
      error -> error
    end
  end

  @impl true
  def account_snapshot(ticket_id, agent_id) do
    Repo.transact(
      fn ->
        ticket =
          Repo.one(
            from(t in TicketRecord,
              join: u in UserRecord,
              on: u.id == t.user_id,
              where:
                t.id == ^ticket_id and t.status == "open" and
                  not is_nil(t.account_access_granted_at),
              select: %{user_id: u.id, username: u.username, display_name: u.display_name}
            )
          )

        if ticket && sandbox_owner?(ticket.user_id) do
          sandboxes =
            Repo.all(
              from(o in OwnerRecord,
                join: s in SandboxRecord,
                on: s.id == o.sandbox_id,
                where: o.user_id == ^ticket.user_id and o.active,
                select: %{
                  name: s.name,
                  slug: s.slug,
                  published: s.published,
                  publishing_suspended: o.publishing_suspended
                }
              )
            )

          Repo.insert!(%AccountAccessEventRecord{
            ticket_id: ticket_id,
            agent_id: agent_id,
            accessed_at: DateTime.utc_now(:second)
          })

          {:ok,
           %{username: ticket.username, display_name: ticket.display_name, sandboxes: sandboxes}}
        else
          {:error, :not_found}
        end
      end,
      mode: :immediate
    )
  end

  @impl true
  def account_access_events(ticket_id, owner_id) do
    Repo.all(
      from(e in AccountAccessEventRecord,
        join: t in TicketRecord,
        on: t.id == e.ticket_id,
        left_join: u in UserRecord,
        on: u.id == e.agent_id,
        where: t.id == ^ticket_id and t.user_id == ^owner_id,
        order_by: [desc: e.accessed_at, desc: e.id],
        limit: 30,
        select: %{username: u.username, accessed_at: e.accessed_at}
      )
    )
  end

  defp ticket_summary(ticket) do
    %{
      id: ticket.id,
      user_id: ticket.user_id,
      subject: ticket.subject,
      description: ticket.description,
      status: ticket.status,
      public: ticket.public,
      diagnostic_summary: ticket.diagnostic_summary,
      account_access_granted_at: ticket.account_access_granted_at,
      inserted_at: ticket.inserted_at,
      updated_at: ticket.updated_at
    }
  end

  defp escape_like(value) do
    value
    |> String.replace("\\", "\\\\")
    |> String.replace("%", "\\%")
    |> String.replace("_", "\\_")
  end
end
