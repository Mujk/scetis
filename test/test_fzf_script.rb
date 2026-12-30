# frozen_string_literal: true

require "test_helper"
require "open3"

# Runs contrib/scetis-fzf with stand-ins for fzf and scetis.
class TestFzfScript < Scetis::TestCase
  SCRIPT = File.expand_path("../contrib/scetis-fzf", __dir__)

  def setup
    super
    @bin = File.join(TEST_HOME, "bin")
    @calls = File.join(TEST_HOME, "calls")
    write_script(File.join(@bin, "scetis"), <<~SH)
      [ "$1" = show ] && exit 0
      printf '%s|' "$@" > '#{@calls}'
    SH
  end

  def test_selected_note_is_edited_without_file_marker
    assert_equal "edit|todo|", run_with_fzf(output: 'to\ntodo [is file]\n', status: 0)
  end

  def test_unmatched_query_is_added
    assert_equal "add|new|", run_with_fzf(output: 'new\n', status: 1)
  end

  def test_empty_query_does_nothing
    assert_nil run_with_fzf(output: '\n', status: 1)
  end

  def test_cancelling_does_nothing
    assert_nil run_with_fzf(output: 'query\n', status: 130)
  end

  def test_missing_fzf_is_reported
    _, err, status = Open3.capture3({ "PATH" => @bin }, "/bin/sh", SCRIPT)

    assert_equal 1, status.exitstatus
    assert_match(/fzf is required/, err)
  end

  private

  # Returns the arguments scetis was finally called with, or nil if it wasn't.
  def run_with_fzf(output:, status:)
    write_script(File.join(@bin, "fzf"), "cat > /dev/null\nprintf '#{output}'\nexit #{status}\n")
    Open3.capture3({ "PATH" => "#{@bin}:#{ENV.fetch('PATH')}" }, "/bin/sh", SCRIPT)
    File.read(@calls) if File.exist?(@calls)
  end
end
