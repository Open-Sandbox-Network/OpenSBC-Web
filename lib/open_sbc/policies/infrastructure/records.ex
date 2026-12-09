defmodule OpenSbc.Policies.Infrastructure.PolicySourceRecord do
  @moduledoc false

  use Ecto.Schema

  schema "policy_sources" do
    field :sandbox_id, :id
    field :kind, :string
    field :url, :string
    field :manual, :boolean, default: false
    field :status, :string, default: "pending"
    field :last_checked_at, :utc_datetime
    field :last_changed_at, :utc_datetime
  end
end

defmodule OpenSbc.Policies.Infrastructure.PolicyVersionRecord do
  @moduledoc false

  use Ecto.Schema

  schema "policy_versions" do
    field :source_id, :id
    field :sandbox_id, :id
    field :kind, :string
    field :url, :string
    field :text, :string
    field :digest, :string
    field :captured_at, :utc_datetime
  end
end
