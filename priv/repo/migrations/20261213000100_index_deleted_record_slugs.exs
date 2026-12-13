defmodule OpenSbc.Repo.Migrations.IndexDeletedRecordSlugs do
  use Ecto.Migration

  def change do
    create index(:record_entries, [:sandbox_slug], where: "sandbox_id IS NULL")
  end
end
