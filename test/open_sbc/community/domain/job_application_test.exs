defmodule OpenSbc.Community.Domain.JobApplicationTest do
  use ExUnit.Case, async: true

  alias OpenSbc.Community.Domain.JobApplication

  test "normalises the candidate email and starts at received" do
    assert {:ok, fields} =
             JobApplication.validate_submission(%{
               "candidate_name" => "Taylor Candidate",
               "candidate_email" => "TAYLOR@example.com",
               "resume_url" => "https://example.com/resume",
               "portfolio_url" => "",
               "cover_letter" => "I would love to help."
             })

    assert fields.candidate_email == "taylor@example.com"
    assert fields.status == "received"
  end

  test "rejects malformed email and non-web resume links" do
    assert {:error, {:invalid, errors}} =
             JobApplication.validate_submission(%{
               "candidate_name" => "Taylor Candidate",
               "candidate_email" => "not-an-email",
               "resume_url" => "javascript:alert(1)",
               "cover_letter" => "I would love to help."
             })

    assert Keyword.has_key?(errors, :candidate_email)
    assert Keyword.has_key?(errors, :resume_url)
  end

  test "accepts only known pipeline stages" do
    assert {:ok, %{status: "interview", internal_notes: "Strong portfolio."}} =
             JobApplication.validate_review(%{
               "status" => "interview",
               "internal_notes" => "Strong portfolio."
             })

    assert {:error, {:invalid, [status: _]}} =
             JobApplication.validate_review(%{"status" => "hacked"})
  end
end
