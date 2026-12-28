defmodule OpenSbc.Repo.Migrations.AddSupportAccountConsent do
  use Ecto.Migration

  def change do
    alter table(:support_tickets) do
      add :account_access_granted_at, :utc_datetime
    end

    create table(:support_account_access_events) do
      add :ticket_id, references(:support_tickets, on_delete: :delete_all), null: false
      add :agent_id, references(:users, on_delete: :nilify_all)
      add :accessed_at, :utc_datetime, null: false
    end

    create index(:support_account_access_events, [:ticket_id, :accessed_at])
  end
end
