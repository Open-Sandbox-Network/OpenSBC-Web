defmodule OpenSbc.Repo.Migrations.CreateJobApplications do
  use Ecto.Migration

  def change do
    create table(:sandbox_job_applications) do
      add :job_id, references(:sandbox_jobs, on_delete: :delete_all), null: false
      add :candidate_name, :string, null: false
      add :candidate_email, :string, null: false
      add :resume_url, :string
      add :portfolio_url, :string
      add :cover_letter, :text, null: false
      add :status, :string, null: false, default: "received"
      add :internal_notes, :text

      timestamps(type: :utc_datetime)
    end

    create unique_index(:sandbox_job_applications, [:job_id, :candidate_email])
    create index(:sandbox_job_applications, [:job_id, :status, :inserted_at])
  end
end
