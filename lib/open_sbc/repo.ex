defmodule OpenSbc.Repo do
  use Ecto.Repo,
    otp_app: :open_sbc,
    adapter: Ecto.Adapters.SQLite3
end
