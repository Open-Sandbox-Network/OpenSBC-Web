defmodule OpenSbc.Community.Domain.RolloutNoticeInputTest do
  use ExUnit.Case, async: true

  alias OpenSbc.Community.Domain.RolloutNoticeInput

  @valid %{
    "visible_from" => "2026-12-30T00:00:00Z",
    "visible_until" => "2027-01-20T00:00:00Z",
    "enabled" => "true"
  }

  test "parses the notice schedule" do
    assert {:ok, %{enabled: true, visible_from: ~U[2026-12-30 00:00:00Z]}} =
             RolloutNoticeInput.parse(@valid)
  end

  test "rejects an end at or before the start" do
    assert {:error, {:invalid, [visible_until: _]}} =
             RolloutNoticeInput.parse(Map.put(@valid, "visible_until", @valid["visible_from"]))
  end
end
