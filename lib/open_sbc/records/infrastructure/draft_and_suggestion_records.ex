defmodule OpenSbc.Records.Infrastructure.RecordDraftRecord do
  @moduledoc false

  use Ecto.Schema

  @primary_key {:token_digest, :string, autogenerate: false}

  schema "record_drafts" do
    field :user_id, :id
    field :sandbox_id, :id
    field :action, :string
    field :content, :string
    field :expires_at, :utc_datetime
  end
end

defmodule OpenSbc.Records.Infrastructure.RecordSuggestionRecord do
  @moduledoc false

  use Ecto.Schema

  schema "record_suggestions" do
    field :sandbox_id, :id
    field :user_id, :id
    field :title, :string
    field :body, :string
    field :occurred_on, :date
    field :status, :string, default: "pending"
    field :reviewed_by_id, :id
    field :reviewed_at, :utc_datetime

    timestamps(type: :utc_datetime, updated_at: false)
  end
end
