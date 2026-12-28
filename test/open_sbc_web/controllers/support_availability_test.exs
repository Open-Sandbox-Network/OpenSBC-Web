defmodule OpenSbcWeb.SupportAvailabilityTest do
  use OpenSbcWeb.ConnCase, async: false

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.FeatureFlags.Infrastructure.FeatureFlagRecord
  alias OpenSbc.Repo
  alias OpenSbc.Support.Infrastructure.TicketRecord

  test "public support portal follows its feature flag", %{conn: conn} do
    flag = Repo.get!(FeatureFlagRecord, "support_portal")
    flag = flag |> Ecto.Changeset.change(enabled: false) |> Repo.update!()
    assert html_response(get(conn, ~p"/support"), 404)

    flag |> Ecto.Changeset.change(enabled: true, starts_at: nil) |> Repo.update!()
    assert html_response(get(build_conn(), ~p"/support"), 200) =~ "Support"
  end

  test "users can still reach their tickets and privacy controls while support is disabled", %{
    conn: conn
  } do
    flag = Repo.get!(FeatureFlagRecord, "support_portal")
    flag |> Ecto.Changeset.change(enabled: false) |> Repo.update!()
    user = Repo.insert!(%UserRecord{username: "support-owner", password_hash: "test"})

    ticket =
      Repo.insert!(%TicketRecord{user_id: user.id, subject: "My issue", description: "Help"})

    html = conn |> sign_in(user) |> get(~p"/support") |> html_response(200)
    assert html =~ "My issue"
    assert html =~ "revoke consent"
    refute html =~ "Search public tickets"
    assert html =~ "/support/tickets/#{ticket.id}"
  end

  test "administrators can open the support queue and resolve a ticket", %{conn: conn} do
    admin = Repo.insert!(%UserRecord{username: "admin", role: "admin", password_hash: "test"})
    user = Repo.insert!(%UserRecord{username: "requester", password_hash: "test"})

    ticket =
      Repo.insert!(%TicketRecord{
        user_id: user.id,
        subject: "Missing listing",
        description: "Help"
      })

    conn = sign_in(conn, admin)
    assert get(conn, ~p"/admin/support") |> html_response(200) =~ ticket.subject

    response = put(conn, ~p"/admin/support/#{ticket.id}", %{"status" => "resolved"})
    assert redirected_to(response) == ~p"/support/tickets/#{ticket.id}"
    assert Repo.get!(TicketRecord, ticket.id).status == "resolved"
  end

  test "support agents have a queue without admin links or status controls", %{conn: conn} do
    agent =
      Repo.insert!(%UserRecord{username: "agent", role: "support_agent", password_hash: "test"})

    conn = sign_in(conn, agent)
    html = conn |> get(~p"/support/queue") |> html_response(200)
    refute html =~ ~s(href="/admin")
    assert html_response(get(conn, ~p"/admin/support"), 403)
    assert html_response(put(conn, ~p"/admin/support/1", %{"status" => "resolved"}), 403)
  end

  test "malformed support queries and oversized ticket IDs return not found", %{conn: conn} do
    flag = Repo.get!(FeatureFlagRecord, "support_portal")
    flag |> Ecto.Changeset.change(enabled: true, starts_at: nil) |> Repo.update!()

    assert html_response(get(conn, ~p"/support", %{"q" => %{"term" => "help"}}), 404)
    assert html_response(get(conn, ~p"/support/tickets/99999999999999999999"), 404)
  end

  test "invalid ticket and reply fields can be redisplayed as validation errors", %{conn: conn} do
    user =
      Repo.insert!(%UserRecord{username: "agent", role: "support_agent", password_hash: "test"})

    conn = sign_in(conn, user)

    params = %{"subject" => "My issue", "description" => %{"text" => "Help"}}
    response = post(conn, ~p"/support/tickets", %{"ticket" => params})
    assert html_response(response, 422) =~ "Describe the issue."

    ticket =
      Repo.insert!(%TicketRecord{user_id: user.id, subject: "My issue", description: "Help"})

    reply = %{"body" => %{"text" => "Update"}}
    response = post(conn, ~p"/support/tickets/#{ticket.id}/replies", %{"reply" => reply})
    assert html_response(response, 422) =~ "Enter a reply."
  end
end
