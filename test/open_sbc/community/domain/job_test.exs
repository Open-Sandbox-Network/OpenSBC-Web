defmodule OpenSbc.Community.Domain.JobTest do
  use ExUnit.Case, async: true

  alias OpenSbc.Community.Domain.Job

  @required_fields %{
    "title" => "Community moderator",
    "position_type" => "moderator",
    "description" => "Help keep the community welcoming.",
    "requirements" => "Be respectful and responsive."
  }

  test "the built-in ATS is opt-in and legacy instructions may be omitted" do
    assert {:ok, default_job} = Job.validate(@required_fields, :scheduled)
    assert default_job.ats_enabled == false
    assert default_job.application_method == ""

    assert {:ok, ats_job} =
             Job.validate(
               Map.put(@required_fields, "ats_enabled", "true"),
               :on
             )

    assert ats_job.ats_enabled == true
  end

  test "the ATS launches January 1 and retires manual applications January 22" do
    assert {:ok, before_launch} =
             Job.validate(
               Map.put(@required_fields, "ats_enabled", "true"),
               :scheduled
             )

    assert before_launch.ats_enabled == false

    assert {:ok, optional_period} = Job.validate(@required_fields, :on)
    assert optional_period.ats_enabled == false

    assert {:ok, migrated} =
             Job.validate(
               Map.put(@required_fields, "application_method", "Email the team"),
               :required
             )

    assert migrated.ats_enabled == true
    assert migrated.application_method == ""
    refute Job.ats_enabled_for?(%{ats_enabled: false}, :on)
    assert Job.ats_enabled_for?(%{ats_enabled: false}, :required)
  end

  test "public views hide old application instructions once ATS is mandatory" do
    job = %{ats_enabled: false, application_method: "Email the team"}

    assert Job.public_application_view(job, :on).application_method == "Email the team"

    assert Job.public_application_view(job, :required) ==
             %{ats_enabled: true, application_method: ""}
  end
end
