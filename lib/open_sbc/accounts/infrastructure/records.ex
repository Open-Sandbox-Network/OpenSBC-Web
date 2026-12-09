defmodule OpenSbc.Accounts.Infrastructure.UserRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime]

  schema "users" do
    field :username, :string
    field :password_hash, :string, redact: true
    field :role, :string, default: "user"
    field :display_name, :string
    field :bio, :string
    field :suggestions_banned, :boolean, default: false
    field :initiative_member, :boolean, default: false
    field :email, :string
    field :email_verified_at, :utc_datetime
    field :listing_limit, :integer

    belongs_to :avatar, OpenSbc.Media.Infrastructure.MediaRecord,
      type: :string,
      foreign_key: :avatar_media_id

    belongs_to :banner, OpenSbc.Media.Infrastructure.MediaRecord,
      type: :string,
      foreign_key: :banner_media_id

    timestamps()
  end
end

defmodule OpenSbc.Accounts.Infrastructure.UserTokenRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime, updated_at: false]

  schema "user_tokens" do
    field :token_hash, :string, redact: true
    field :context, :string
    field :sent_to, :string
    field :expires_at, :utc_datetime
    field :consumed_at, :utc_datetime

    belongs_to :user, OpenSbc.Accounts.Infrastructure.UserRecord

    timestamps()
  end
end

defmodule OpenSbc.Accounts.Infrastructure.TotpRecord do
  @moduledoc false

  use Ecto.Schema

  @primary_key {:user_id, :id, autogenerate: false}
  @timestamps_opts [type: :utc_datetime, updated_at: false]

  schema "user_totp" do
    field :secret, :string, redact: true
    field :confirmed_at, :utc_datetime
    field :last_used_step, :integer

    timestamps()
  end
end

defmodule OpenSbc.Accounts.Infrastructure.RecoveryCodeRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime, updated_at: false]

  schema "recovery_codes" do
    field :code_hash, :string, redact: true
    field :used_at, :utc_datetime

    belongs_to :user, OpenSbc.Accounts.Infrastructure.UserRecord

    timestamps()
  end
end

defmodule OpenSbc.Accounts.Infrastructure.PasskeyRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime, updated_at: false]

  schema "passkeys" do
    field :credential_id, :string
    field :name, :string
    field :algorithm, :integer
    field :public_key_jwk, :string
    field :sign_count, :integer, default: 0
    field :transports, :string
    field :aaguid, :string
    field :backed_up, :boolean, default: false
    field :last_used_at, :utc_datetime

    belongs_to :user, OpenSbc.Accounts.Infrastructure.UserRecord

    timestamps()
  end
end

defmodule OpenSbc.Accounts.Infrastructure.DiscordLinkRecord do
  @moduledoc false

  use Ecto.Schema

  @primary_key {:user_id, :id, autogenerate: false}

  schema "discord_links" do
    field :discord_user_id, :string
    field :discord_username, :string
    field :discord_global_name, :string
    field :linked_at, :utc_datetime
  end
end

defmodule OpenSbc.Accounts.Infrastructure.AuthEventRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime, updated_at: false]

  schema "auth_events" do
    field :user_id, :id
    field :username, :string
    field :event, :string
    field :outcome, :string
    field :reason, :string
    field :ip, :string
    field :user_agent, :string

    timestamps()
  end
end
