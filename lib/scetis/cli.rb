# frozen_string_literal: true

require "thor"
require "tempfile"

module Scetis
  class CLI < Thor
    desc "show", "show all notes"
    def show
      with_db do |db|
        db.all_notes.each do |note|
          puts "[#{note['id']}] #{note['title']}: #{note['content']}"
        end
      end
    end

    desc "find ID", "find note"
    def find(id)
      with_db do |db|
        note = db.find_note(id.to_i)
        puts "[#{note['id']}] #{note['title']}\n#{note['content']}" if note
      end
    end

    desc "add TITLE", "new note"
    def add(title)
      content = read_from_kakoune
      return if content.nil? || content.strip.empty?

      with_db do |db|
        id = db.add_note(title, content)
      end
    end

    desc "delete ID", "Delete note"
    def delete(id)
      with_db do |db|
        db.delete_note(id.to_i)
      end
    end

    private

    def read_from_kakoune
      Tempfile.create(["scetis-", ".txt"]) do |file|
        file.close
        initial_mtime = File.mtime(file.path)

        system("kak", file.path)

        return nil if File.mtime(file.path) == initial_mtime

        File.read(file.path)
      end
    end


    def with_db
      db = Scetis::DB.new(Scetis::DEFAULT_DB_PATH)
      yield db
    rescue SQLite3::Exception => e
      warn "Database error: #{e.message}"
      exit 1
    ensure
      db&.close
    end
  end
end
