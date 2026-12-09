defmodule OpenSbc.Verification.Infrastructure.VerificationRecord do
  @moduledoc false

  use Ecto.Schema

  @primary_key {:sandbox_id, :id, autogenerate: false}
  @timestamps_opts [type: :utc_datetime]

  schema "sandbox_verifications" do
    field :domain, :string
    field :method, :string
    field :token, :string, redact: true
    field :status, :string, default: "pending"
    field :verified_at, :utc_datetime
    field :last_checked_at, :utc_datetime
    field :failure_count, :integer, default: 0
    field :last_error, :string

    belongs_to :revoked_by, OpenSbc.Accounts.Infrastructure.UserRecord
    field :revoked_at, :utc_datetime

    timestamps()
  end
end
