# frozen_string_literal: true

require "thor"
require "tempfile"
require "fileutils"
require "shellwords"

module Scetis
  class CLI < Thor
    def self.exit_on_failure?
      true
    end

    desc "version", "show version"
    def version
      puts Scetis::VERSION
    end

    desc "show", "show all notes"
    def show
      with_db do |db|
        db.all_notes.each do |note|
          puts "#{note['title']}#{' [is file]' if note['is_file'] == 1}"
        end
      end
    end

    desc "find TITLE", "find note"
    def find(title)
      title = title.downcase
      with_db do |db|
        note = db.find_note(title)
        puts "#{note['title']}#{' [is file]' if note['is_file'] == 1}\n#{note['content']}"
      end
    end

    desc "add TITLE", "new note, TITLE must be a single unique word"
    def add(title)
      title = title.downcase
      with_db do |db|
        check_new_title(db, title)

        content = read_from_editor
        next if content.nil? || content.strip.empty?

        db.add_note(title, content)
      end
    end

    desc "file TITLE (0 | 1)", "save note as file in ~/notes (1) or not (0)"
    def file(title, is_file)
      title = title.downcase
      return unless %w[0 1].include?(is_file)

      with_db do |db|
        note = db.find_note(title)
        next if is_file == "1" && !write_note_file(note)

        db.set_file(title, is_file.to_i)
      end
    end

    desc "edit TITLE", "edit note"
    def edit(title)
      title = title.downcase
      with_db do |db|
        note = db.find_note(title)
        path = Scetis::Config.note_path(title)
        is_file = note["is_file"] == 1
        current = is_file && File.exist?(path) ? File.read(path) : note["content"]

        content = read_from_editor(current)
        next if content.nil? || content.strip.empty?

        if is_file
          FileUtils.mkdir_p(Scetis::Config.notes_dir)
          File.write(path, content)
        end
        db.update_content(title, content)
      end
    end

    desc "rename TITLE NEW_TITLE", "rename note, NEW_TITLE must be a single unique word"
    def rename(title, new_title)
      title = title.downcase
      new_title = new_title.downcase
      with_db do |db|
        note = db.find_note(title)
        check_new_title(db, new_title)

        db.rename_note(title, new_title) do
          rename_note_file(title, new_title) if note["is_file"] == 1
        end
      end
    end

    desc "delete TITLE", "Delete note"
    def delete(title)
      title = title.downcase
      with_db do |db|
        db.delete_note(title)
      end
    end

    private

    def check_new_title(db, title)
      abort "Title must be a single word: #{title.inspect}" unless title.match?(/\A[^[:space:]]+\z/)
      abort "Note already exists: #{title}" if db.note_exists?(title)
    end

    def rename_note_file(title, new_title)
      path = Scetis::Config.note_path(title)
      new_path = Scetis::Config.note_path(new_title)
      return if path == new_path
      raise Error, "File already exists, not overwritten: #{new_path}" if File.exist?(new_path)

      File.rename(path, new_path) if File.exist?(path)
    rescue SystemCallError => e
      raise Error, "Could not rename file: #{e.message}"
    end

    def write_note_file(note)
      FileUtils.mkdir_p(Scetis::Config.notes_dir)
      path = Scetis::Config.note_path(note["title"])
      File.open(path, File::WRONLY | File::CREAT | File::EXCL) { |f| f.write(note["content"]) }
      true
    rescue Errno::EEXIST
      warn "File already exists, not overwritten: #{path}"
      false
    end

    def read_from_editor(initial = "")
      Tempfile.create(["scetis-", ".txt"]) do |file|
        file.write(initial)
        file.close
        initial_mtime = File.mtime(file.path)

        editor = Scetis::Config.editor
        warn "Editor not found: #{editor}" if system(*editor.shellsplit, file.path).nil?

        content = File.read(file.path)
        return nil if File.mtime(file.path) == initial_mtime && content.b == initial.b

        content
      end
    end

    def with_db
      db = Scetis::DB.new(Scetis::DEFAULT_DB_PATH)
      yield db
    rescue Scetis::Error => e
      warn e.message
      exit 1
    rescue SQLite3::Exception => e
      warn "Database error: #{e.message}"
      exit 1
    ensure
      db&.close
    end
  end
end
