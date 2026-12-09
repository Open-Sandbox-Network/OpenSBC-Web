defmodule OpenSbc.Repo.Migrations.CreateProfiles do
  use Ecto.Migration

  def change do
    create table(:user_source_links) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :url, :string, null: false, collation: "nocase"
      add :host, :string, null: false
      add :forge, :string, null: false
      add :handle, :string, null: false
      add :repo, :string
      add :label, :string

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create unique_index(:user_source_links, [:user_id, :url])

    create table(:user_sandbox_profiles, primary_key: false) do
      add :user_id, references(:users, on_delete: :delete_all), primary_key: true
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), primary_key: true
      add :favourite, :boolean, null: false, default: false
      add :sandbox_username, :string
      add :profile_url, :string

      timestamps(type: :utc_datetime, inserted_at: false)
    end

    create index(:user_sandbox_profiles, [:sandbox_id])

    create table(:user_vouches, primary_key: false) do
      add :voucher_id, references(:users, on_delete: :delete_all), primary_key: true
      add :vouched_id, references(:users, on_delete: :delete_all), primary_key: true
      add :note, :string

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:user_vouches, [:vouched_id, :inserted_at])
  end
end
