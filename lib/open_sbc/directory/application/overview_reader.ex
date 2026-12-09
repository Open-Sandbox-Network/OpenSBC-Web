defmodule OpenSbc.Directory.Application.OverviewReader do
  @moduledoc false

  alias OpenSbc.Directory.Domain.SandboxOverview

  @callback screenshots(sandbox_id :: pos_integer()) :: [SandboxOverview.screenshot()]
  @callback member_profile(user_id :: pos_integer()) :: SandboxOverview.member() | nil

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
