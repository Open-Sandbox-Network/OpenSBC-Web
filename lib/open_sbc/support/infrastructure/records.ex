defmodule OpenSbc.Support.Infrastructure.TicketRecord do
  @moduledoc false

  use Ecto.Schema
  import Ecto.Changeset

  @timestamps_opts [type: :utc_datetime]

  schema "support_tickets" do
    field :subject, :string
    field :description, :string
    field :status, :string, default: "open"
    field :public, :boolean, default: false
    field :diagnostic_summary, :string
    field :account_access_granted_at, :utc_datetime

    belongs_to :user, OpenSbc.Accounts.Infrastructure.UserRecord

    timestamps()
  end

  def changeset(ticket, attrs) do
    ticket
    |> cast(attrs, [:user_id, :subject, :description, :public, :diagnostic_summary])
    |> validate_required([:user_id, :subject, :description])
  end
end

defmodule OpenSbc.Support.Infrastructure.AccountAccessEventRecord do
  @moduledoc false

  use Ecto.Schema

  schema "support_account_access_events" do
    belongs_to :ticket, OpenSbc.Support.Infrastructure.TicketRecord
    belongs_to :agent, OpenSbc.Accounts.Infrastructure.UserRecord
    field :accessed_at, :utc_datetime
  end
end

defmodule OpenSbc.Support.Infrastructure.ReplyRecord do
  @moduledoc false

  use Ecto.Schema
  import Ecto.Changeset

  @timestamps_opts [type: :utc_datetime]

  schema "support_replies" do
    field :body, :string
    field :public, :boolean, default: true

    belongs_to :ticket, OpenSbc.Support.Infrastructure.TicketRecord
    belongs_to :user, OpenSbc.Accounts.Infrastructure.UserRecord

    timestamps()
  end

  def changeset(reply, attrs) do
    reply
    |> cast(attrs, [:ticket_id, :user_id, :body, :public])
    |> validate_required([:ticket_id, :user_id, :body])
  end
end

defmodule OpenSbc.Support.Infrastructure.DiagnosticConsentRecord do
  @moduledoc false

  use Ecto.Schema

  @primary_key {:user_id, :id, autogenerate: false}
  @timestamps_opts [type: :utc_datetime, updated_at: false]

  schema "support_diagnostic_consents" do
    field :enabled, :boolean, default: true
    field :updated_at, :utc_datetime
  end
end

defmodule OpenSbc.Support.Infrastructure.DiagnosticEventRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime, updated_at: false]

  schema "support_diagnostic_events" do
    field :path, :string
    field :status_code, :integer

    belongs_to :user, OpenSbc.Accounts.Infrastructure.UserRecord

    timestamps()
  end
end
