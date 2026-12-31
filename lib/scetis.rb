# frozen_string_literal: true

require_relative "scetis/version"
require_relative "scetis/db"
require_relative "scetis/cli"
require_relative "scetis/config"

module Scetis
  class Error < StandardError; end
  DATA_DIR = File.join(ENV.fetch("XDG_DATA_HOME", File.expand_path("~/.local/share")), "scetis")
  DEFAULT_DB_PATH = File.join(DATA_DIR, "scetis.db")
  CONFIG_DIR = File.join(ENV.fetch("XDG_CONFIG_HOME", File.expand_path("~/.config")), "scetis")
  CONFIG_PATH = File.join(CONFIG_DIR, "config.yml")
  DEFAULT_NOTES_DIR = File.expand_path("~/notes")
  DEFAULT_EDITOR = "nano"
end
