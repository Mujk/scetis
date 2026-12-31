# frozen_string_literal: true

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
    end

    def set_file(title, is_file)
      @db.execute("UPDATE notes SET is_file = ? WHERE title = ?", [is_file, title])
    end

    def update_content(title, content)
      @db.execute("UPDATE notes SET content = ? WHERE title = ?", [content, title])
    end

    def rename_note(title, new_title)
      @db.transaction do
        @db.execute("UPDATE notes SET title = ? WHERE title = ?", [new_title, title])
        raise Error, "Note not found: #{title}" if @db.changes.zero?

        yield if block_given?
      end
    end

    def all_notes
      @db.execute("SELECT title, content, is_file FROM notes ORDER BY rowid DESC")
    end

    def note_exists?(title)
      !@db.get_first_row("SELECT 1 FROM notes WHERE title = ?", [title]).nil?
    end

    def find_note(title)
      @db.get_first_row("SELECT title, content, is_file FROM notes WHERE title = ?", [title]) ||
        raise(Error, "Note not found: #{title}")
    end

    def delete_note(title)
      @db.execute("DELETE FROM notes WHERE title = ?", [title])
      raise Error, "Note not found: #{title}" if @db.changes.zero?
    end

    def close
      @db&.close
    end

    private

    def setup
      @db.execute(<<~SQL)
        CREATE TABLE IF NOT EXISTS notes (
          title TEXT PRIMARY KEY NOT NULL,
          content TEXT NOT NULL,
          is_file INTEGER NOT NULL DEFAULT 0
        )
      SQL
    end
  end
end
