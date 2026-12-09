defmodule OpenSbc.Records.Infrastructure.RecordTransferRecord do
  @moduledoc false

  use Ecto.Schema

  schema "record_transfers" do
    field :sandbox_id, :id
    field :from_user_id, :id
    field :to_user_id, :id
    field :message, :string
    field :status, :string, default: "pending"
    field :expires_at, :utc_datetime
    field :resolved_at, :utc_datetime

    timestamps(type: :utc_datetime, updated_at: false)
  end
end
