defmodule OpenSbc.Records.Infrastructure.RecordEntryRecord do
  @moduledoc false

  use Ecto.Schema

  schema "record_entries" do
    field :sandbox_id, :id
    field :chain_sandbox_id, :integer
    field :sandbox_slug, :string
    field :sandbox_name, :string
    field :sequence, :integer
    field :kind, :string
    field :title, :string
    field :body, :string
    field :occurred_on, :date
    field :corrects_sequence, :integer
    field :signers, :string
    field :recorded_at, :utc_datetime
    field :previous_hash, :string
    field :hash, :string
    field :signature, :string
    field :key_id, :string
  end
end
