require "sqlite3"
require "fileutils"

module Scetis
    class DB
        def initialize(path)
            FileUtils.mkdir_p(File.dirname(path))
            @db = SQLite3::Database.new(path, results_as_hash: true)
            @db.busy_timeout = 5000
            @db.execute("PRAGMA journal_mode = WAL")
            @db.execute("PRAGMA foreign_keys = ON")
            setup
        end

        def add_note(title, content)
            @db.execute("INSERT INTO notes (title, content) VALUES (?, ?)", [title, content])
            @db.last_insert_row_id
        end

        def all_notes
            @db.execute("SELECT id, title, content FROM notes ORDER BY id DESC")
        end

        def find_note(id)
            @db.get_first_row("SELECT id, title, content FROM notes WHERE id = ?", [id])
        end

        def delete_note(id)
            @db.execute("DELETE FROM notes WHERE id = ?", [id])
            @db.changes > 0
        end

        def close
            @db&.close
        end

        private

        def setup
          @db.execute(<<~SQL)
            CREATE TABLE IF NOT EXISTS notes (
              id INTEGER PRIMARY KEY,
              title TEXT NOT NULL,
              content TEXT NOT NULL
            )
          SQL
        end
    end
end
