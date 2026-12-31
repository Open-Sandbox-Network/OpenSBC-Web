defmodule OpenSbc.Repo.Migrations.AddRecordSearchIndex do
  use Ecto.Migration

  @index "record_search"
  @table "record_entries"
  @columns ~w(title body sandbox_name)

  def up do
    column_list = Enum.join(@columns, ", ")
    new_values = Enum.map_join(@columns, ", ", &"new.#{&1}")
    old_values = Enum.map_join(@columns, ", ", &"old.#{&1}")

    execute("""
    CREATE VIRTUAL TABLE #{@index} USING fts5(
      #{column_list},
      content = '#{@table}',
      content_rowid = 'id',
      tokenize = 'trigram case_sensitive 0 remove_diacritics 1'
    )
    """)

    execute("""
    CREATE TRIGGER #{@index}_after_insert AFTER INSERT ON #{@table} BEGIN
      INSERT INTO #{@index} (rowid, #{column_list}) VALUES (new.id, #{new_values});
    END
    """)

    execute("""
    CREATE TRIGGER #{@index}_after_delete AFTER DELETE ON #{@table} BEGIN
      INSERT INTO #{@index} (#{@index}, rowid, #{column_list}) VALUES ('delete', old.id, #{old_values});
    END
    """)

    execute("""
    CREATE TRIGGER #{@index}_after_update AFTER UPDATE OF #{column_list} ON #{@table} BEGIN
      INSERT INTO #{@index} (#{@index}, rowid, #{column_list}) VALUES ('delete', old.id, #{old_values});
      INSERT INTO #{@index} (rowid, #{column_list}) VALUES (new.id, #{new_values});
    END
    """)

    execute("INSERT INTO #{@index} (#{@index}) VALUES ('rebuild')")
  end

  def down do
    for suffix <- ~w(after_insert after_delete after_update) do
      execute("DROP TRIGGER IF EXISTS #{@index}_#{suffix}")
    end

    execute("DROP TABLE IF EXISTS #{@index}")
  end
end
