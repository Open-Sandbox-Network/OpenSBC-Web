defmodule OpenSbc.Repo.Migrations.CreateSearchIndexes do
  use Ecto.Migration

  @indexes [
    {"sandbox_search", "sandboxes",
     ~w(name description tags website_url website_status client_status)},
    {"user_search", "users", ~w(username display_name)},
    {"review_search", "reviews", ~w(title body pros cons personal_experience)},
    {"technology_search", "technologies", ~w(name slug)}
  ]

  def up do
    for {index, table, columns} <- @indexes do
      column_list = Enum.join(columns, ", ")
      new_values = Enum.map_join(columns, ", ", &"new.#{&1}")
      old_values = Enum.map_join(columns, ", ", &"old.#{&1}")

      execute("""
      CREATE VIRTUAL TABLE #{index} USING fts5(
        #{column_list},
        content = '#{table}',
        content_rowid = 'id',
        tokenize = 'trigram case_sensitive 0 remove_diacritics 1'
      )
      """)

      execute("""
      CREATE TRIGGER #{index}_after_insert AFTER INSERT ON #{table} BEGIN
        INSERT INTO #{index} (rowid, #{column_list}) VALUES (new.id, #{new_values});
      END
      """)

      execute("""
      CREATE TRIGGER #{index}_after_delete AFTER DELETE ON #{table} BEGIN
        INSERT INTO #{index} (#{index}, rowid, #{column_list}) VALUES ('delete', old.id, #{old_values});
      END
      """)

      execute("""
      CREATE TRIGGER #{index}_after_update AFTER UPDATE OF #{column_list} ON #{table} BEGIN
        INSERT INTO #{index} (#{index}, rowid, #{column_list}) VALUES ('delete', old.id, #{old_values});
        INSERT INTO #{index} (rowid, #{column_list}) VALUES (new.id, #{new_values});
      END
      """)

      execute("INSERT INTO #{index} (#{index}) VALUES ('rebuild')")
    end
  end

  def down do
    for {index, _table, _columns} <- @indexes do
      for suffix <- ~w(after_insert after_delete after_update) do
        execute("DROP TRIGGER IF EXISTS #{index}_#{suffix}")
      end

      execute("DROP TABLE IF EXISTS #{index}")
    end
  end
end
