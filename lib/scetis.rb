# frozen_string_literal: true

require_relative "scetis/version"
require_relative "scetis/db"
require_relative "scetis/cli"


module Scetis
    class Error < StandardError; end
    DATA_DIR = File.join(ENV.fetch("XDG_DATA_HOME", File.expand_path("~/.local/share")), "scetis")
    DEFAULT_DB_PATH = File.join(DATA_DIR, "scetis.db")
    NOTES_DIR = File.expand_path("~/notes")
end
