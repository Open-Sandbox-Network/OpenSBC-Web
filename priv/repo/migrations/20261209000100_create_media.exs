defmodule OpenSbc.Repo.Migrations.CreateMedia do
  use Ecto.Migration

  def change do
    create table(:media, primary_key: false) do
      add :id, :string, primary_key: true
      add :original_file, :string, null: false
      add :original_type, :string, null: false
      add :original_size, :integer, null: false
      add :display_file, :string
      add :display_size, :integer
      add :width, :integer
      add :height, :integer

      timestamps(type: :utc_datetime, updated_at: false)
    end
  end
end
