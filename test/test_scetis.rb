# frozen_string_literal: true

require "test_helper"
require "open3"
require "rbconfig"

class TestScetis < Scetis::TestCase
  EXECUTABLE = File.expand_path("../exe/scetis", __dir__)

  def test_that_it_has_a_version_number
    refute_nil ::Scetis::VERSION
  end

  def test_database_lives_in_xdg_data_home
    assert_equal File.join(TEST_HOME, "data", "scetis", "scetis.db"), Scetis::DEFAULT_DB_PATH
  end

  def test_executable_runs_the_cli
    out, err, status = Open3.capture3(RbConfig.ruby, EXECUTABLE, "version")

    assert_predicate status, :success?, err
    assert_equal "#{Scetis::VERSION}\n", out
  end
end
