defmodule OpenSbcWeb.ConnCase do
  @moduledoc false

  use ExUnit.CaseTemplate

  using do
    quote do
      @endpoint OpenSbcWeb.Endpoint

      use OpenSbcWeb, :verified_routes

      import Plug.Conn
      import Phoenix.ConnTest
      import OpenSbcWeb.ConnCase
    end
  end

  setup tags do
    OpenSbc.DataCase.setup_sandbox(tags)
    {:ok, conn: Phoenix.ConnTest.build_conn()}
  end

  def sign_in(conn, user) do
    {:ok, token} = OpenSbc.Accounts.Application.StartSession.call(user.id)
    Plug.Test.init_test_session(conn, %{"session_token" => token})
  end
end
