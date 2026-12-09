defmodule OpenSbc.Directory.Infrastructure.SandboxRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime]

  schema "sandboxes" do
    field :name, :string
    field :slug, :string
    field :description, :string
    field :tags, :string
    field :website_url, :string
    field :website_status, :string, default: "Unknown"
    field :client_status, :string, default: "Unknown"
    field :dimension, :string, default: "3D"
    field :access_stage, :string, default: "Open"
    field :notice, :string, default: "none"
    field :community_notice, :string
    field :discord_invite, :string
    field :community_url, :string
    field :published, :boolean, default: true
    field :shut_down_on, :date
    field :shutdown_record_id, :integer
    field :locked, :boolean, default: false

    belongs_to :icon, OpenSbc.Media.Infrastructure.MediaRecord,
      type: :string,
      foreign_key: :icon_media_id

    belongs_to :banner, OpenSbc.Media.Infrastructure.MediaRecord,
      type: :string,
      foreign_key: :banner_media_id

    has_one :owner, OpenSbc.Directory.Infrastructure.OwnerRecord, foreign_key: :sandbox_id

    timestamps()
  end
end

defmodule OpenSbc.Directory.Infrastructure.OwnerRecord do
  @moduledoc false

  use Ecto.Schema

  @primary_key {:sandbox_id, :id, autogenerate: false}

  schema "sandbox_owners" do
    field :assigned_at, :utc_datetime
    field :active, :boolean, default: true
    field :publishing_suspended, :boolean, default: false

    belongs_to :user, OpenSbc.Accounts.Infrastructure.UserRecord
    belongs_to :assigned_by, OpenSbc.Accounts.Infrastructure.UserRecord
  end
end

defmodule OpenSbc.Directory.Infrastructure.OwnerActivityRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime, updated_at: false]

  schema "owner_activity" do
    field :action, :string
    field :target_type, :string
    field :target_id, :integer
    field :details, :string

    belongs_to :user, OpenSbc.Accounts.Infrastructure.UserRecord
    belongs_to :sandbox, OpenSbc.Directory.Infrastructure.SandboxRecord

    timestamps()
  end
end

defmodule OpenSbc.Directory.Infrastructure.ScreenshotRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime, updated_at: false]

  schema "sandbox_screenshots" do
    field :caption, :string
    field :position, :integer, default: 0

    belongs_to :sandbox, OpenSbc.Directory.Infrastructure.SandboxRecord
    belongs_to :media, OpenSbc.Media.Infrastructure.MediaRecord, type: :string
    belongs_to :created_by, OpenSbc.Accounts.Infrastructure.UserRecord

    timestamps()
  end
end

defmodule OpenSbc.Directory.Infrastructure.SourceLinkRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime, updated_at: false]

  schema "sandbox_source_links" do
    field :url, :string
    field :host, :string
    field :forge, :string
    field :handle, :string
    field :repo, :string
    field :label, :string

    belongs_to :sandbox, OpenSbc.Directory.Infrastructure.SandboxRecord
    belongs_to :added_by, OpenSbc.Accounts.Infrastructure.UserRecord

    timestamps()
  end
end

defmodule OpenSbc.Directory.Infrastructure.ClaimRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime, updated_at: false]

  schema "sandbox_claims" do
    field :message, :string
    field :status, :string, default: "pending"
    field :reviewed_at, :utc_datetime

    belongs_to :sandbox, OpenSbc.Directory.Infrastructure.SandboxRecord
    belongs_to :user, OpenSbc.Accounts.Infrastructure.UserRecord
    belongs_to :reviewed_by, OpenSbc.Accounts.Infrastructure.UserRecord

    timestamps()
  end
end

defmodule OpenSbc.Directory.Infrastructure.EditHistoryRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime, updated_at: false]

  schema "sandbox_edit_history" do
    field :fields, :string

    belongs_to :sandbox, OpenSbc.Directory.Infrastructure.SandboxRecord
    belongs_to :user, OpenSbc.Accounts.Infrastructure.UserRecord

    timestamps()
  end
end
