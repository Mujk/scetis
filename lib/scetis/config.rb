# frozen_string_literal: true

require "yaml"
require "fileutils"

module Scetis
  class Config
    CONFIG_DIR = File.join(ENV.fetch("XDG_CONFIG_HOME", File.expand_path("~/.config")), "scetis")
    CONFIG_PATH = File.join(CONFIG_DIR, "config.yml")
    DEFAULT_NOTES_DIR = File.expand_path("~/notes")
    DEFAULT_EDITOR = "nano"

    def self.notes_dir
      return File.expand_path(ENV["SCETIS_NOTES_DIR"]) if ENV["SCETIS_NOTES_DIR"] && !ENV["SCETIS_NOTES_DIR"].empty?

      data = load
      return File.expand_path(data["notes_dir"]) if data["notes_dir"] && !data["notes_dir"].empty?

      DEFAULT_NOTES_DIR
    end

    def self.note_path(title)
      name = title.downcase.gsub(/[^\p{Alnum}]+/, "-")[0, 50]
      File.join(notes_dir, "#{name}.txt")
    end

    def self.editor
      return ENV["SCETIS_EDITOR"] if ENV["SCETIS_EDITOR"] && !ENV["SCETIS_EDITOR"].empty?

      data = load
      return data["editor"] if data["editor"] && !data["editor"].empty?

      DEFAULT_EDITOR
    end

    def self.set_notes_dir(path)
      FileUtils.mkdir_p(CONFIG_DIR)
      data = load
      data["notes_dir"] = File.expand_path(path)
      File.write(CONFIG_PATH, YAML.dump(data))
      data["notes_dir"]
    end

    def self.load
      return {} unless File.exist?(CONFIG_PATH)

      YAML.safe_load_file(CONFIG_PATH) || {}
    end
  end
end

