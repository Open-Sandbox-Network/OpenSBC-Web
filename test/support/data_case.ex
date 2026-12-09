defmodule OpenSbc.DataCase do
  @moduledoc false

  use ExUnit.CaseTemplate

  using do
    quote do
      alias OpenSbc.Repo

      import Ecto.Query
      import OpenSbc.DataCase
    end
  end

  setup tags do
    OpenSbc.DataCase.setup_sandbox(tags)
    :ok
  end

  def setup_sandbox(tags) do
    pid = Ecto.Adapters.SQL.Sandbox.start_owner!(OpenSbc.Repo, shared: not tags[:async])
    on_exit(fn -> Ecto.Adapters.SQL.Sandbox.stop_owner(pid) end)
  end
end
