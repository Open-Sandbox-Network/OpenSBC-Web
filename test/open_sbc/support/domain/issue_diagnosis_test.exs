defmodule OpenSbc.Support.Domain.IssueDiagnosisTest do
  use ExUnit.Case, async: true

  alias OpenSbc.Support.Domain.IssueDiagnosis

  test "uses consented server-error events to give a local diagnosis" do
    message =
      IssueDiagnosis.analyze(
        "The jobs page failed.",
        [%{path: "/jobs", status_code: 500}],
        true
      )

    assert message =~ "1 recent server error"
    assert message =~ "/jobs"
  end

  test "uses local issue rules without server events" do
    message = IssueDiagnosis.analyze("I cannot sign in", [], true)

    assert message =~ "sign-in issue"
  end
end
