defmodule OpenSbc.Repo.Migrations.CreatePendingJobApplications do
  use Ecto.Migration

  def change do
    create table(:pending_job_applications) do
      add :job_id, references(:sandbox_jobs, on_delete: :delete_all), null: false
      add :candidate_name, :string, null: false
      add :candidate_email, :string, null: false
      add :resume_url, :string
      add :portfolio_url, :string
      add :cover_letter, :text, null: false
      add :status, :string, null: false, default: "received"
      add :token_digest, :string, null: false
      add :expires_at, :utc_datetime, null: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:pending_job_applications, [:token_digest])
    create index(:pending_job_applications, [:expires_at])
  end
end
