defmodule OpenSbc.Community.Infrastructure.CommentRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime, updated_at: false]

  schema "sandbox_comments" do
    field :body, :string

    belongs_to :sandbox, OpenSbc.Directory.Infrastructure.SandboxRecord
    belongs_to :user, OpenSbc.Accounts.Infrastructure.UserRecord

    timestamps()
  end
end

defmodule OpenSbc.Community.Infrastructure.UpdateRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime]

  schema "sandbox_updates" do
    field :title, :string
    field :content, :string
    field :status, :string, default: "draft"
    field :published_at, :utc_datetime

    belongs_to :sandbox, OpenSbc.Directory.Infrastructure.SandboxRecord
    belongs_to :author, OpenSbc.Accounts.Infrastructure.UserRecord

    belongs_to :cover, OpenSbc.Media.Infrastructure.MediaRecord,
      type: :string,
      foreign_key: :cover_media_id

    timestamps()
  end
end

defmodule OpenSbc.Community.Infrastructure.UpdateCommentRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime, updated_at: false]

  schema "update_comments" do
    field :content, :string

    belongs_to :update, OpenSbc.Community.Infrastructure.UpdateRecord
    belongs_to :author, OpenSbc.Accounts.Infrastructure.UserRecord

    timestamps()
  end
end

defmodule OpenSbc.Community.Infrastructure.ReactionRecord do
  @moduledoc false

  use Ecto.Schema

  @primary_key false
  @timestamps_opts [type: :utc_datetime, updated_at: false]

  schema "update_reactions" do
    field :reaction, :string, primary_key: true

    belongs_to :update, OpenSbc.Community.Infrastructure.UpdateRecord, primary_key: true
    belongs_to :user, OpenSbc.Accounts.Infrastructure.UserRecord, primary_key: true

    timestamps()
  end
end

defmodule OpenSbc.Community.Infrastructure.JobRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime]

  schema "sandbox_jobs" do
    field :position_type, :string
    field :custom_position, :string
    field :title, :string
    field :description, :string
    field :requirements, :string
    field :additional_info, :string
    field :application_method, :string
    field :compensation_type, :string, default: "volunteer"
    field :compensation_details, :string
    field :status, :string, default: "open"
    field :ats_enabled, :boolean, default: false
    field :deadline, :date
    field :closed_at, :utc_datetime

    belongs_to :sandbox, OpenSbc.Directory.Infrastructure.SandboxRecord
    belongs_to :author, OpenSbc.Accounts.Infrastructure.UserRecord

    timestamps()
  end
end

defmodule OpenSbc.Community.Infrastructure.JobApplicationRecord do
  @moduledoc false

  use Ecto.Schema
  import Ecto.Changeset

  @timestamps_opts [type: :utc_datetime]

  schema "sandbox_job_applications" do
    field :candidate_name, :string
    field :candidate_email, :string
    field :resume_url, :string
    field :portfolio_url, :string
    field :cover_letter, :string
    field :status, :string, default: "received"
    field :internal_notes, :string

    belongs_to :job, OpenSbc.Community.Infrastructure.JobRecord

    timestamps()
  end

  defmodule OpenSbc.Community.Infrastructure.PendingJobApplicationRecord do
    @moduledoc false

    use Ecto.Schema
    import Ecto.Changeset

    @timestamps_opts [type: :utc_datetime]

    schema "pending_job_applications" do
      field :candidate_name, :string
      field :candidate_email, :string
      field :resume_url, :string
      field :portfolio_url, :string
      field :cover_letter, :string
      field :status, :string, default: "received"
      field :token_digest, :string
      field :expires_at, :utc_datetime

      belongs_to :job, OpenSbc.Community.Infrastructure.JobRecord

      timestamps()
    end

    def changeset(application, attributes) do
      application
      |> cast(attributes, [
        :job_id,
        :candidate_name,
        :candidate_email,
        :resume_url,
        :portfolio_url,
        :cover_letter,
        :status,
        :token_digest,
        :expires_at
      ])
      |> validate_required([
        :job_id,
        :candidate_name,
        :candidate_email,
        :cover_letter,
        :status,
        :token_digest,
        :expires_at
      ])
      |> unique_constraint(:token_digest)
    end
  end

  def changeset(application, attributes) do
    application
    |> cast(attributes, [
      :job_id,
      :candidate_name,
      :candidate_email,
      :resume_url,
      :portfolio_url,
      :cover_letter,
      :status
    ])
    |> validate_required([:job_id, :candidate_name, :candidate_email, :cover_letter, :status])
    |> unique_constraint(:candidate_email,
      name: :sandbox_job_applications_job_id_candidate_email_index
    )
  end
end

defmodule OpenSbc.Community.Infrastructure.SiteNoticeRecord do
  @moduledoc false

  use Ecto.Schema

  @primary_key false

  schema "site_notices" do
    field :notice_key, :string, primary_key: true
    field :visible_from, :utc_datetime
    field :visible_until, :utc_datetime
    field :enabled, :boolean, default: true
  end
end

defmodule OpenSbc.Community.Infrastructure.SuggestionRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime]

  schema "sandbox_suggestions" do
    field :title, :string
    field :details, :string
    field :source_url, :string
    field :status, :string, default: "pending"
    field :reviewed_at, :utc_datetime

    belongs_to :sandbox, OpenSbc.Directory.Infrastructure.SandboxRecord
    belongs_to :user, OpenSbc.Accounts.Infrastructure.UserRecord
    belongs_to :reviewed_by, OpenSbc.Accounts.Infrastructure.UserRecord

    timestamps()
  end
end

defmodule OpenSbc.Community.Infrastructure.SuggestionVoteRecord do
  @moduledoc false

  use Ecto.Schema

  @primary_key false
  @timestamps_opts [type: :utc_datetime, updated_at: false]

  schema "suggestion_votes" do
    belongs_to :suggestion, OpenSbc.Community.Infrastructure.SuggestionRecord, primary_key: true
    belongs_to :user, OpenSbc.Accounts.Infrastructure.UserRecord, primary_key: true

    timestamps()
  end
end
