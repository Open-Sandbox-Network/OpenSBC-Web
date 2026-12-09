defmodule OpenSbc.Repo.Migrations.CreateVerification do
  use Ecto.Migration

  def change do
    create table(:sandbox_verifications, primary_key: false) do
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), primary_key: true
      add :domain, :string, null: false
      add :method, :string
      add :token, :string, null: false
      add :status, :string, null: false, default: "pending"
      add :verified_at, :utc_datetime
      add :last_checked_at, :utc_datetime
      add :failure_count, :integer, null: false, default: 0
      add :last_error, :string
      add :revoked_by_id, references(:users, on_delete: :nilify_all)
      add :revoked_at, :utc_datetime

      timestamps(type: :utc_datetime)
    end

    create index(:sandbox_verifications, [:status, :last_checked_at])
  end
end
