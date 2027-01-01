defmodule OpenSbc.Advertising.Domain.HouseAdInputTest do
  use ExUnit.Case, async: true

  alias OpenSbc.Advertising.Domain.HouseAdInput

  @valid %{
    "title" => "Explore the new features",
    "path" => "/jobs",
    "surface" => "home",
    "position" => "2",
    "active" => "true"
  }

  test "accepts a local promotion" do
    assert {:ok, %{surface: "home", position: 2, active: true}} = HouseAdInput.parse(@valid)

    assert {:ok, %{path: "/jobs#open-roles"}} =
             HouseAdInput.parse(Map.put(@valid, "path", "/jobs#open-roles"))
  end

  test "rejects unsafe links and unsupported placements" do
    for path <- ["javascript:alert(1)", "//example.com", "/\\example.com", "https://example.com"] do
      assert {:error, {:invalid, errors}} = HouseAdInput.parse(Map.put(@valid, "path", path))
      assert Keyword.has_key?(errors, :path)
    end

    assert {:error, {:invalid, errors}} = HouseAdInput.parse(Map.put(@valid, "surface", "other"))
    assert Keyword.has_key?(errors, :surface)
  end
end
