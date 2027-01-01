defmodule OpenSbc.Support.AccountAccessTest do
  use OpenSbc.DataCase, async: false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Directory.Infrastructure.{OwnerRecord, SandboxRecord}
  alias OpenSbc.Protection.Application.ClearAttempts
  alias OpenSbc.Support.Application.SupportPortal
  alias OpenSbc.Support.Infrastructure.{EctoSupportRepository, TicketRecord}

  setup do
    owner = Repo.insert!(%UserRecord{username: "sandboxowner", password_hash: "test"})
    agent = Repo.insert!(%UserRecord{username: "supportagent", password_hash: "test"})
    other = Repo.insert!(%UserRecord{username: "otheruser", password_hash: "test"})
    sandbox = Repo.insert!(%SandboxRecord{name: "Example", slug: "example"})

    ownership =
      Repo.insert!(%OwnerRecord{
        sandbox_id: sandbox.id,
        user_id: owner.id,
        assigned_at: DateTime.utc_now(:second),
        active: true
      })

    ticket =
      Repo.insert!(%TicketRecord{
        user_id: owner.id,
        subject: "Help",
        description: "My sandbox isn't working."
      })

    %{
      owner: %Viewer{id: owner.id, username: owner.username, role: :user},
      agent: %Viewer{id: agent.id, username: agent.username, role: :support_agent},
      other: %Viewer{id: other.id, username: other.username, role: :user},
      ticket: ticket,
      ownership: ownership
    }
  end

  test "support agents have support access but not administrative powers", %{agent: agent} do
    assert Viewer.support?(agent)
    refute Viewer.staff?(agent)
    assert {:error, :forbidden} = AccountPolicy.require_staff(agent)
    refute AccountPolicy.can_change_role?(agent, :user)
  end

  test "support staff can find resolved tickets and reopen them", %{
    agent: agent,
    ticket: ticket
  } do
    admin = %Viewer{id: 3, username: "admin", role: :admin}
    assert :ok = SupportPortal.set_status(ticket.id, admin, "resolved")
    assert {:ok, tickets} = SupportPortal.staff_queue(agent, "resolved")
    assert Enum.any?(tickets, &(&1.id == ticket.id))
    assert :ok = SupportPortal.set_status(ticket.id, admin, "open")
    assert {:ok, tickets} = SupportPortal.staff_queue(agent, "open")
    assert Enum.any?(tickets, &(&1.id == ticket.id))
  end

  test "only the ticket owner may grant and revoke account access", context do
    %{owner: owner, agent: agent, other: other, ticket: ticket} = context

    assert {:error, :not_found} = SupportPortal.account_snapshot(ticket.id, agent)
    assert {:error, :not_found} = SupportPortal.set_account_consent(ticket.id, other, true)
    assert :ok = SupportPortal.set_account_consent(ticket.id, owner, true)
    assert {:error, :forbidden} = SupportPortal.account_snapshot(ticket.id, other)
    assert {:ok, snapshot} = SupportPortal.account_snapshot(ticket.id, agent)
    assert snapshot.username == owner.username
    assert [%{name: "Example"}] = snapshot.sandboxes
    refute Map.has_key?(snapshot, :email)

    assert [%{username: "supportagent"}] =
             EctoSupportRepository.account_access_events(ticket.id, owner.id)

    assert :ok = SupportPortal.set_account_consent(ticket.id, owner, false)
    assert {:error, :not_found} = SupportPortal.account_snapshot(ticket.id, agent)
  end

  test "access requires active ownership and ends when the ticket is resolved", context do
    %{owner: owner, agent: agent, ticket: ticket, ownership: ownership} = context
    assert :ok = SupportPortal.set_account_consent(ticket.id, owner, true)
    assert {:ok, %{can_view_account: true}} = SupportPortal.show_ticket(ticket.id, agent)
    ownership |> Ecto.Changeset.change(active: false) |> Repo.update!()
    assert {:ok, %{can_view_account: false}} = SupportPortal.show_ticket(ticket.id, agent)
    assert {:error, :not_found} = SupportPortal.account_snapshot(ticket.id, agent)
    assert {:error, :not_owner} = SupportPortal.set_account_consent(ticket.id, owner, true)

    ownership |> Ecto.Changeset.change(active: true) |> Repo.update!()
    assert :ok = EctoSupportRepository.set_status(ticket.id, "resolved")
    assert {:error, :not_found} = SupportPortal.account_snapshot(ticket.id, agent)
    assert :ok = EctoSupportRepository.set_status(ticket.id, "open")
    assert {:error, :not_found} = SupportPortal.account_snapshot(ticket.id, agent)
  end

  test "asking to use diagnostics for a ticket does not opt into future recording", %{
    owner: owner
  } do
    on_exit(fn -> ClearAttempts.call("support-ticket", owner.id) end)

    params = %{
      "subject" => "Error",
      "description" => "Page failed",
      "diagnostics_consent" => "true"
    }

    assert {:ok, _id} = SupportPortal.create_ticket(owner, params)
    refute SupportPortal.diagnostic_consent?(owner)

    :ok = SupportPortal.set_diagnostic_consent(owner, true)
    :ok = EctoSupportRepository.record_server_error(owner.id, "/jobs", 500)
    assert {:ok, id} = SupportPortal.create_ticket(owner, params)
    assert {:ok, %{ticket: ticket}} = SupportPortal.show_ticket(id, owner)
    assert ticket.diagnostic_summary =~ "/jobs"
  end

  test "revoking diagnostic consent deletes events and saved summaries", %{owner: owner} do
    on_exit(fn -> ClearAttempts.call("support-ticket", owner.id) end)

    :ok = SupportPortal.set_diagnostic_consent(owner, true)
    :ok = EctoSupportRepository.record_server_error(owner.id, "/jobs/:id", 500)

    assert {:ok, ticket_id} =
             SupportPortal.create_ticket(owner, %{
               "subject" => "Error",
               "description" => "Page failed",
               "diagnostics_consent" => "true"
             })

    assert {:ok, %{ticket: %{diagnostic_summary: summary}}} =
             SupportPortal.show_ticket(ticket_id, owner)

    assert summary =~ "/jobs/:id"
    assert :ok = SupportPortal.set_diagnostic_consent(owner, false)
    assert EctoSupportRepository.recent_diagnostics(owner.id, 20) == []

    assert {:ok, %{ticket: %{diagnostic_summary: nil}}} =
             SupportPortal.show_ticket(ticket_id, owner)
  end

  test "corrections to an invalid ticket do not exhaust the ticket allowance", %{owner: owner} do
    on_exit(fn -> ClearAttempts.call("support-ticket", owner.id) end)

    for _ <- 1..5 do
      assert {:error, {:invalid, _}} = SupportPortal.create_ticket(owner, %{})
    end

    assert {:ok, _id} =
             SupportPortal.create_ticket(owner, %{
               "subject" => "Error",
               "description" => "Page failed"
             })
  end
end
