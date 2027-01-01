defmodule OpenSbc.FeatureFlags.Infrastructure.FeatureFlagRecord do
  @moduledoc false

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:key, :string, autogenerate: false}

  schema "feature_flags" do
    field :enabled, :boolean, default: true
    field :starts_at, :utc_datetime
    field :ends_at, :utc_datetime
    field :trial_until, :utc_datetime
    field :required_at, :utc_datetime
  end

  def changeset(record, attrs) do
    record
    |> cast(attrs, [:key, :enabled, :starts_at, :ends_at, :trial_until, :required_at])
    |> validate_required([:key, :enabled])
    |> unique_constraint(:key)
  end
end
