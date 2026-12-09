defmodule OpenSbc.Reviews.Infrastructure.ReviewRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime]

  schema "reviews" do
    field :rating, :integer
    field :title, :string
    field :body, :string
    field :pros, :string
    field :cons, :string
    field :personal_experience, :string
    field :featured, :boolean, default: false
    field :owner_response, :string
    field :owner_response_at, :utc_datetime
    field :written_at, :utc_datetime

    belongs_to :sandbox, OpenSbc.Directory.Infrastructure.SandboxRecord
    belongs_to :user, OpenSbc.Accounts.Infrastructure.UserRecord
    belongs_to :owner_response_by, OpenSbc.Accounts.Infrastructure.UserRecord

    timestamps()
  end
end

defmodule OpenSbc.Reviews.Infrastructure.ReviewVoteRecord do
  @moduledoc false

  use Ecto.Schema

  @primary_key false
  @timestamps_opts [type: :utc_datetime, updated_at: false]

  schema "review_votes" do
    belongs_to :review, OpenSbc.Reviews.Infrastructure.ReviewRecord, primary_key: true
    belongs_to :user, OpenSbc.Accounts.Infrastructure.UserRecord, primary_key: true

    timestamps()
  end
end
