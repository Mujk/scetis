# frozen_string_literal: true

$LOAD_PATH.unshift File.expand_path("../lib", __dir__)

require "fileutils"
require "tmpdir"

# Scetis resolves its paths from the environment when it is loaded, so the
# environment has to be redirected before requiring it. This keeps the tests
# away from the real config, database and notes.
TEST_HOME = Dir.mktmpdir("scetis-test-")
ENV["HOME"] = TEST_HOME
ENV["XDG_DATA_HOME"] = File.join(TEST_HOME, "data")
ENV["XDG_CONFIG_HOME"] = File.join(TEST_HOME, "config")
ENV.delete("SCETIS_EDITOR")
ENV.delete("SCETIS_NOTES_DIR")

require "scetis"

require "minitest/autorun"

Minitest.after_run { FileUtils.remove_entry(TEST_HOME) }

module Scetis
  class TestCase < Minitest::Test
    def setup
      FileUtils.rm_rf(Dir.children(TEST_HOME).map { |name| File.join(TEST_HOME, name) })
      ENV.delete("SCETIS_EDITOR")
      ENV.delete("SCETIS_NOTES_DIR")
    end

    private

    def write_config(yaml)
      FileUtils.mkdir_p(Config::CONFIG_DIR)
      File.write(Config::CONFIG_PATH, yaml)
    end

    def write_script(path, body)
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, "#!/bin/sh\n#{body}")
      File.chmod(0o755, path)
      path
    end
  end
end
