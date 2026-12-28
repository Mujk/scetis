# frozen_string_literal: true

require "thor"
require "tempfile"
require "fileutils"
require "shellwords"

module Scetis
  class CLI < Thor
    desc "show", "show all notes"
    def show
      with_db do |db|
        db.all_notes.each do |note|
          puts "[#{note['id']}] #{note['title']} is file: #{note['is_file']}"
        end
      end
    end

    desc "find ID", "find note"
    def find(id)
      with_db do |db|
        note = db.find_note(id.to_i)
        puts "[#{note['id']}] #{note['title']} is file: #{note['is_file']}\n#{note['content']}" if note
      end
    end

    desc "add TITLE", "new note"
    def add(title)
      content = read_from_editor
      return if content.nil? || content.strip.empty?

      with_db do |db|
        id = db.add_note(title, content)
      end
    end

    desc "file ID (0 | 1)", "save note as file in ~/notes (1) or not (0)"
    def file(id, is_file)
      return unless %w[0 1].include?(is_file)

      with_db do |db|
        note = db.find_note(id.to_i)
        next unless note

        write_note_file(note) if is_file == "1"
        db.set_file(note["id"], is_file.to_i)
      end
    end

    desc "edit ID", "edit note"
    def edit(id)
      with_db do |db|
        note = db.find_note(id.to_i)
        path = note_path(note)
        is_file = note["is_file"] == 1
        current = is_file && File.exist?(path) ? File.read(path) : note["content"]

        content = read_from_editor(current)
        next if content.nil? || content.strip.empty?

        if is_file
          FileUtils.mkdir_p(Scetis::Config.notes_dir)
          File.write(path, content)
        end
        db.update_content(note["id"], content)
      end
    end

    desc "delete ID", "Delete note"
    def delete(id)
      with_db do |db|
        db.delete_note(id.to_i)
      end
    end

    private

    def write_note_file(note)
      FileUtils.mkdir_p(Scetis::Config.notes_dir)
      path = note_path(note)
      File.open(path, File::WRONLY | File::CREAT | File::EXCL) { |f| f.write(note["content"]) }
    rescue Errno::EEXIST
      warn "File already exists, not overwritten: #{path}"
    end

    def note_path(note)
      name = note["title"].downcase.gsub(/[^\p{Alnum}]+/, "-")[0, 50]
      File.join(Scetis::Config.notes_dir, "#{note['id']}-#{name}.txt")
    end

    def read_from_editor(initial = "")
      Tempfile.create(["scetis-", ".txt"]) do |file|
        file.write(initial)
        file.close
        initial_mtime = File.mtime(file.path)

        editor = Scetis::Config.editor
        warn "Editor not found: #{editor}" if system(*editor.shellsplit, file.path).nil?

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
