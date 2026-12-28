defmodule OpenSbc.Community.ManageRolloutNoticeTest do
  use OpenSbc.DataCase, async: false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.ManageRolloutNotice
  alias OpenSbc.Community.Infrastructure.EctoJobApplicationNoticeRepository

  @admin %Viewer{id: 1, username: "admin", role: :admin}
  @user %Viewer{id: 2, username: "user", role: :user}
  @agent %Viewer{id: 3, username: "agent", role: :support_agent}
  @now ~U[2027-01-01 00:00:00Z]

  test "staff can edit and disable the notice, while users cannot" do
    assert {:error, :forbidden} = ManageRolloutNotice.get(@user)
    assert {:error, :forbidden} = ManageRolloutNotice.update(@user, %{})
    assert {:error, :forbidden} = ManageRolloutNotice.get(@agent)

    attrs = %{
      "visible_from" => "2026-12-30T00:00:00Z",
      "visible_until" => "2027-01-20T00:00:00Z",
      "enabled" => "false"
    }

    assert :ok = ManageRolloutNotice.update(@admin, attrs)
    assert {:ok, %{enabled: false}} = ManageRolloutNotice.get(@admin)
    refute EctoJobApplicationNoticeRepository.active?("new-ats", @now)
  end
end
