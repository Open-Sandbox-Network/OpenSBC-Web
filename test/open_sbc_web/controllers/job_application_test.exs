defmodule OpenSbcWeb.JobApplicationTest do
  use OpenSbcWeb.ConnCase, async: false

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Community.Application.{ConfirmJobApplication, SubmitJobApplication}

  alias OpenSbc.Community.Infrastructure.{
    JobApplicationRecord,
    JobRecord,
    PendingJobApplicationRecord
  }

  alias OpenSbc.Directory.Infrastructure.{OwnerRecord, SandboxRecord}
  alias OpenSbc.FeatureFlags.Infrastructure.FeatureFlagRecord
  alias OpenSbc.Repo

  @application %{
    "candidate_name" => "Taylor",
    "candidate_email" => "taylor@example.com",
    "cover_letter" => "I would love to help."
  }

  setup %{conn: conn} do
    Repo.get!(FeatureFlagRecord, "ats_applications")
    |> Ecto.Changeset.change(enabled: true, starts_at: nil, required_at: nil)
    |> Repo.update!()

    owner = Repo.insert!(%UserRecord{username: "hiring", password_hash: "test"})
    sandbox = Repo.insert!(%SandboxRecord{name: "Example", slug: "example", published: true})

    Repo.insert!(%OwnerRecord{
      sandbox_id: sandbox.id,
      user_id: owner.id,
      assigned_at: DateTime.utc_now(:second),
      active: true
    })

    job =
      Repo.insert!(%JobRecord{
        sandbox_id: sandbox.id,
        author_id: owner.id,
        position_type: "moderator",
        title: "Moderator",
        description: "Help the community",
        requirements: "Experience",
        application_method: "Contact us",
        ats_enabled: true
      })

    %{job: job, sandbox: sandbox, manager: sign_in(conn, owner)}
  end

  test "managers can edit manual jobs without seeing applicant controls", %{
    manager: manager,
    job: job
  } do
    job |> Ecto.Changeset.change(ats_enabled: false) |> Repo.update!()
    html = manager |> get(~p"/jobs/#{job.id}") |> html_response(200)
    assert html =~ ~s(href="/jobs/#{job.id}/edit")
    assert html =~ ~s(id="apply")
    refute html =~ "Review applicants"
    refute html =~ "Manual applications are scheduled to retire"
  end

  test "an unpublished listing cannot receive public applications", %{
    conn: conn,
    manager: manager,
    job: job,
    sandbox: sandbox
  } do
    sandbox |> Ecto.Changeset.change(published: false) |> Repo.update!()
    html = manager |> get(~p"/jobs/#{job.id}") |> html_response(200)
    assert html =~ "Review applicants"
    refute html =~ "Send application"
    response = post(conn, ~p"/jobs/#{job.id}/applications", %{"application" => @application})
    assert html_response(response, 404)
    refute Repo.exists?(JobApplicationRecord)
  end

  test "non-text application links return field errors and preserve the other inputs", %{
    conn: conn,
    job: job
  } do
    params =
      Map.merge(@application, %{"resume_url" => ["bad"], "portfolio_url" => %{"url" => "bad"}})

    response = post(conn, ~p"/jobs/#{job.id}/applications", %{"application" => params})
    html = html_response(response, 422)
    assert html =~ "Enter a valid HTTP or HTTPS link for your resume link."
    assert html =~ "Enter a valid HTTP or HTTPS link for your portfolio link."
    assert html =~ @application["candidate_email"]
    refute Repo.exists?(JobApplicationRecord)
  end

  test "managers can review each applicant independently", %{
    conn: conn,
    manager: manager,
    job: job
  } do
    path = ~p"/jobs/#{job.id}/applications"

    for {email, index} <- Enum.with_index(["taylor@example.com", "alex@example.com"]) do
      params = Map.put(@application, "candidate_email", email)
      submit_and_confirm(job, params, "198.51.100.#{index + 1}")
    end

    assert html_response(get(conn, path), 403)
    page = manager |> get(path) |> html_response(200) |> LazyHTML.from_document()
    ids = page |> LazyHTML.query(".community-job-review select") |> LazyHTML.attribute("id")
    assert length(Enum.uniq(ids)) == 2

    application = Repo.get_by!(JobApplicationRecord, candidate_email: "taylor@example.com")
    review = %{"status" => "interview", "internal_notes" => "Strong portfolio."}

    response =
      put(manager, ~p"/jobs/#{job.id}/applications/#{application.id}", %{"application" => review})

    assert redirected_to(response) == path
    assert Repo.reload!(application).status == "interview"

    assert Repo.get_by!(JobApplicationRecord, candidate_email: "alex@example.com").status ==
             "received"
  end

  test "applications are not stored until the applicant confirms their email", %{job: job} do
    token = submit_for_confirmation(job, @application, "198.51.100.20")

    refute Repo.exists?(JobApplicationRecord)
    assert Repo.exists?(PendingJobApplicationRecord)
    assert {:ok, job.id} = ConfirmJobApplication.call(token)
    assert Repo.exists?(JobApplicationRecord)
    refute Repo.exists?(PendingJobApplicationRecord)
    assert {:error, :invalid} = ConfirmJobApplication.call(token)
  end

  test "confirmation links submit the application", %{conn: conn, job: job} do
    token = submit_for_confirmation(job, @application, "198.51.100.21")

    response = get(conn, ~p"/job-applications/confirm/#{token}")

    assert redirected_to(response) == ~p"/jobs/#{job.id}"
    assert Repo.exists?(JobApplicationRecord)
  end

  test "repeat submissions do not disclose whether the address is already on file", %{
    conn: conn,
    job: job
  } do
    path = ~p"/jobs/#{job.id}/applications"
    first = post(conn, path, %{"application" => @application})
    second = post(conn, path, %{"application" => @application})

    assert redirected_to(first) == ~p"/jobs/#{job.id}" <> "#application-received"
    assert redirected_to(second) == redirected_to(first)
    assert get_flash(first, :info) == get_flash(second, :info)
  end

  test "applicant records are not cacheable", %{manager: manager, job: job} do
    response = get(manager, ~p"/jobs/#{job.id}/applications")
    assert response.status == 200
    assert Plug.Conn.get_resp_header(response, "cache-control") == ["no-store"]
  end

  defp submit_and_confirm(job, params, client_ip) do
    token = submit_for_confirmation(job, params, client_ip)
    assert {:ok, job.id} = ConfirmJobApplication.call(token)
  end

  defp submit_for_confirmation(job, params, client_ip) do
    token_ref = make_ref()

    link_for = fn token ->
      Process.put(token_ref, token)
      "https://open-sbc.org/job-applications/confirm/#{token}"
    end

    assert {:ok, :verification_sent} =
             SubmitJobApplication.call(Integer.to_string(job.id), params, client_ip, link_for)

    token = Process.get(token_ref)
    Process.delete(token_ref)
    token
  end
end
