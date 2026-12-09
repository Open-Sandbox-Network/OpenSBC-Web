defmodule OpenSbc.Repo.Migrations.CreateAccounts do
  use Ecto.Migration

  def change do
    create table(:users) do
      add :username, :string, null: false, collation: "nocase"
      add :password_hash, :string, null: false
      add :role, :string, null: false, default: "user"
      add :display_name, :string
      add :bio, :text
      add :avatar_media_id, references(:media, type: :string, on_delete: :nilify_all)
      add :banner_media_id, references(:media, type: :string, on_delete: :nilify_all)
      add :suggestions_banned, :boolean, null: false, default: false
      add :initiative_member, :boolean, null: false, default: false
      add :email, :string, collation: "nocase"
      add :email_verified_at, :utc_datetime
      add :listing_limit, :integer

      timestamps(type: :utc_datetime)
    end

    create unique_index(:users, [:username])
    create unique_index(:users, [:email])

    create table(:user_tokens) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :token_hash, :string, null: false
      add :context, :string, null: false
      add :sent_to, :string
      add :expires_at, :utc_datetime, null: false
      add :consumed_at, :utc_datetime

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create unique_index(:user_tokens, [:token_hash])
    create index(:user_tokens, [:user_id, :context])
    create index(:user_tokens, [:expires_at])

    create table(:user_totp, primary_key: false) do
      add :user_id, references(:users, on_delete: :delete_all), primary_key: true
      add :secret, :string, null: false
      add :confirmed_at, :utc_datetime
      add :last_used_step, :integer

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create table(:recovery_codes) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :code_hash, :string, null: false
      add :used_at, :utc_datetime

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:recovery_codes, [:user_id, :used_at])

    create table(:passkeys) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :credential_id, :string, null: false
      add :name, :string, null: false
      add :algorithm, :integer, null: false
      add :public_key_jwk, :text, null: false
      add :sign_count, :integer, null: false, default: 0
      add :transports, :string
      add :aaguid, :string
      add :backed_up, :boolean, null: false, default: false
      add :last_used_at, :utc_datetime

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create unique_index(:passkeys, [:credential_id])
    create index(:passkeys, [:user_id])

    create table(:discord_links, primary_key: false) do
      add :user_id, references(:users, on_delete: :delete_all), primary_key: true
      add :discord_user_id, :string, null: false
      add :discord_username, :string, null: false
      add :discord_global_name, :string
      add :linked_at, :utc_datetime, null: false
    end

    create unique_index(:discord_links, [:discord_user_id])

    create table(:auth_events) do
      add :user_id, references(:users, on_delete: :nilify_all)
      add :username, :string
      add :event, :string, null: false
      add :outcome, :string, null: false
      add :reason, :string
      add :ip, :string
      add :user_agent, :string

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:auth_events, [:user_id, :inserted_at])
    create index(:auth_events, [:ip, :inserted_at])
  end
end
