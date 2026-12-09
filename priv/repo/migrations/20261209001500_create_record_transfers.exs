defmodule OpenSbc.Repo.Migrations.CreateRecordTransfers do
  use Ecto.Migration

  def change do
    create table(:record_transfers) do
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), null: false
      add :from_user_id, references(:users, on_delete: :delete_all), null: false
      add :to_user_id, references(:users, on_delete: :delete_all), null: false
      add :message, :text
      add :status, :string, null: false, default: "pending"
      add :expires_at, :utc_datetime, null: false
      add :resolved_at, :utc_datetime

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create unique_index(:record_transfers, [:sandbox_id],
             where: "status = 'pending'",
             name: :record_transfers_one_pending
           )

    create index(:record_transfers, [:to_user_id, :status])
  end
end
