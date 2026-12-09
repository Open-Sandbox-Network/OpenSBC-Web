defmodule OpenSbc.Profiles.Infrastructure.UserSourceLinkRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime, updated_at: false]

  schema "user_source_links" do
    field :url, :string
    field :host, :string
    field :forge, :string
    field :handle, :string
    field :repo, :string
    field :label, :string

    belongs_to :user, OpenSbc.Accounts.Infrastructure.UserRecord

    timestamps()
  end
end

defmodule OpenSbc.Profiles.Infrastructure.SandboxProfileRecord do
  @moduledoc false

  use Ecto.Schema

  @primary_key false
  @timestamps_opts [type: :utc_datetime, inserted_at: false]

  schema "user_sandbox_profiles" do
    field :favourite, :boolean, default: false
    field :sandbox_username, :string
    field :profile_url, :string

    belongs_to :user, OpenSbc.Accounts.Infrastructure.UserRecord, primary_key: true
    belongs_to :sandbox, OpenSbc.Directory.Infrastructure.SandboxRecord, primary_key: true

    timestamps()
  end
end

defmodule OpenSbc.Profiles.Infrastructure.VouchRecord do
  @moduledoc false

  use Ecto.Schema

  @primary_key false
  @timestamps_opts [type: :utc_datetime, updated_at: false]

  schema "user_vouches" do
    field :note, :string

    belongs_to :voucher, OpenSbc.Accounts.Infrastructure.UserRecord, primary_key: true
    belongs_to :vouched, OpenSbc.Accounts.Infrastructure.UserRecord, primary_key: true

    timestamps()
  end
end
