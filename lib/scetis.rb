# frozen_string_literal: true

require_relative "scetis/version"
require_relative "scetis/version"
require_relative "scetis/cli"


module Scetis
    class Error < StandardError; end
    DEFAULT_DB_PATH = File.expand_path("~/.scetis/scetis.db")
end
