defmodule OpenSbc.Repo.Migrations.CreateReviews do
  use Ecto.Migration

  def change do
    create table(:reviews) do
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :rating, :integer, null: false
      add :title, :string
      add :body, :text
      add :pros, :text
      add :cons, :text
      add :personal_experience, :text
      add :featured, :boolean, null: false, default: false
      add :owner_response, :text
      add :owner_response_by_id, references(:users, on_delete: :nilify_all)
      add :owner_response_at, :utc_datetime
      add :written_at, :utc_datetime, null: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:reviews, [:sandbox_id, :user_id])
    create index(:reviews, [:user_id])
    create index(:reviews, [:sandbox_id, :featured, :written_at])

    create table(:review_votes, primary_key: false) do
      add :review_id, references(:reviews, on_delete: :delete_all), primary_key: true
      add :user_id, references(:users, on_delete: :delete_all), primary_key: true

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:review_votes, [:user_id])
  end
end
