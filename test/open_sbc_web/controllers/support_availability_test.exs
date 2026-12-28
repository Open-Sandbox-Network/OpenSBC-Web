defmodule OpenSbcWeb.SupportAvailabilityTest do
  use OpenSbcWeb.ConnCase, async: true

  alias OpenSbc.Accounts.Application.StartSession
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

    {:ok, token} = StartSession.call(user.id)

    conn = Plug.Test.init_test_session(conn, %{"session_token" => token})
    html = conn |> get(~p"/support") |> html_response(200)
    assert html =~ "My issue"
    assert html =~ "revoke consent"
    refute html =~ "Search public tickets"
    assert html =~ "/support/tickets/#{ticket.id}"
  end
end
