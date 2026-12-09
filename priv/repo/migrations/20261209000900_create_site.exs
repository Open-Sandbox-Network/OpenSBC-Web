defmodule OpenSbc.Repo.Migrations.CreateSite do
  use Ecto.Migration

  def change do
    create table(:site_banners) do
      add :message, :string, null: false
      add :level, :string, null: false, default: "info"
      add :link_url, :string
      add :link_label, :string
      add :active, :boolean, null: false, default: false
      add :created_by_id, references(:users, on_delete: :nilify_all)

      timestamps(type: :utc_datetime)
    end

    create unique_index(:site_banners, [:active],
             where: "active = 1",
             name: :site_banners_one_active
           )
  end
end
