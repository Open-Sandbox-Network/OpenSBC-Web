defmodule OpenSbc.Technologies.Infrastructure.CategoryRecord do
  @moduledoc false

  use Ecto.Schema

  schema "technology_categories" do
    field :name, :string
    field :slug, :string
    field :position, :integer, default: 0
    field :group_name, :string
  end
end

defmodule OpenSbc.Technologies.Infrastructure.TechnologyRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime]

  schema "technologies" do
    field :name, :string
    field :slug, :string

    belongs_to :icon, OpenSbc.Media.Infrastructure.MediaRecord,
      type: :string,
      foreign_key: :icon_media_id

    belongs_to :created_by, OpenSbc.Accounts.Infrastructure.UserRecord

    many_to_many :categories, OpenSbc.Technologies.Infrastructure.CategoryRecord,
      join_through: "technology_category_links",
      join_keys: [technology_id: :id, category_id: :id]

    timestamps()
  end
end

defmodule OpenSbc.Technologies.Infrastructure.AssignmentRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime, updated_at: false]

  schema "sandbox_technologies" do
    belongs_to :sandbox, OpenSbc.Directory.Infrastructure.SandboxRecord
    belongs_to :technology, OpenSbc.Technologies.Infrastructure.TechnologyRecord
    belongs_to :category, OpenSbc.Technologies.Infrastructure.CategoryRecord
    belongs_to :assigned_by, OpenSbc.Accounts.Infrastructure.UserRecord

    timestamps()
  end
end

defmodule OpenSbc.Technologies.Infrastructure.CategoryLabelRecord do
  @moduledoc false

  use Ecto.Schema

  @primary_key false
  @timestamps_opts [type: :utc_datetime, updated_at: false]

  schema "sandbox_category_labels" do
    field :label, :string

    belongs_to :sandbox, OpenSbc.Directory.Infrastructure.SandboxRecord, primary_key: true
    belongs_to :category, OpenSbc.Technologies.Infrastructure.CategoryRecord, primary_key: true

    timestamps()
  end
end

defmodule OpenSbc.Technologies.Infrastructure.SuggestionRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime]

  schema "technology_suggestions" do
    field :proposed_name, :string
    field :proposed_slug, :string
    field :note, :string
    field :source_url, :string
    field :status, :string, default: "pending"
    field :decline_reason, :string
    field :reviewed_at, :utc_datetime

    belongs_to :sandbox, OpenSbc.Directory.Infrastructure.SandboxRecord
    belongs_to :user, OpenSbc.Accounts.Infrastructure.UserRecord
    belongs_to :technology, OpenSbc.Technologies.Infrastructure.TechnologyRecord
    belongs_to :category, OpenSbc.Technologies.Infrastructure.CategoryRecord
    belongs_to :resolved_technology, OpenSbc.Technologies.Infrastructure.TechnologyRecord
    belongs_to :reviewed_by, OpenSbc.Accounts.Infrastructure.UserRecord

    timestamps()
  end
end

defmodule OpenSbc.Technologies.Infrastructure.SuggestionVoteRecord do
  @moduledoc false

  use Ecto.Schema

  @primary_key false
  @timestamps_opts [type: :utc_datetime, updated_at: false]

  schema "technology_suggestion_votes" do
    belongs_to :suggestion, OpenSbc.Technologies.Infrastructure.SuggestionRecord,
      primary_key: true

    belongs_to :user, OpenSbc.Accounts.Infrastructure.UserRecord, primary_key: true

    timestamps()
  end
end
