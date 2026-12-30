# frozen_string_literal: true

require "test_helper"

class TestConfig < Scetis::TestCase
  Config = Scetis::Config

  def test_defaults_without_config_file
    assert_equal({}, Config.load)
    assert_equal "nano", Config.editor
    assert_equal File.join(TEST_HOME, "notes"), Config.notes_dir
  end

  def test_empty_config_file_uses_defaults
    write_config("")

    assert_equal({}, Config.load)
    assert_equal "nano", Config.editor
  end

  def test_values_from_config_file
    write_config("notes_dir: /srv/notes\neditor: nvim\n")

    assert_equal "/srv/notes", Config.notes_dir
    assert_equal "nvim", Config.editor
  end

  def test_environment_overrides_config_file
    write_config("notes_dir: /srv/notes\neditor: nvim\n")
    ENV["SCETIS_NOTES_DIR"] = "/env/notes"
    ENV["SCETIS_EDITOR"] = "vi"

    assert_equal "/env/notes", Config.notes_dir
    assert_equal "vi", Config.editor
  end

  def test_empty_environment_variables_are_ignored
    write_config("notes_dir: /srv/notes\neditor: nvim\n")
    ENV["SCETIS_NOTES_DIR"] = ""
    ENV["SCETIS_EDITOR"] = ""

    assert_equal "/srv/notes", Config.notes_dir
    assert_equal "nvim", Config.editor
  end

  def test_empty_config_values_use_defaults
    write_config("notes_dir: ''\neditor: ''\n")

    assert_equal File.join(TEST_HOME, "notes"), Config.notes_dir
    assert_equal "nano", Config.editor
  end

  def test_notes_dir_expands_home
    write_config("notes_dir: ~/from-config\n")

    assert_equal File.join(TEST_HOME, "from-config"), Config.notes_dir

    ENV["SCETIS_NOTES_DIR"] = "~/from-env"

    assert_equal File.join(TEST_HOME, "from-env"), Config.notes_dir
  end

  def test_note_path_sanitizes_title
    ENV["SCETIS_NOTES_DIR"] = "/n"

    assert_equal "/n/todo.txt", Config.note_path("ToDo")
    assert_equal "/n/a-b.txt", Config.note_path("a/._b")
    assert_equal "/n/über.txt", Config.note_path("über")
  end

  def test_note_path_cannot_escape_notes_dir
    ENV["SCETIS_NOTES_DIR"] = "/n"

    assert_equal "/n", File.dirname(File.expand_path(Config.note_path("../../etc/passwd")))
  end

  def test_note_path_truncates_long_titles
    assert_equal "#{'a' * 50}.txt", File.basename(Config.note_path("a" * 80))
  end

  def test_set_notes_dir_persists_and_keeps_other_settings
    write_config("editor: nvim\n")

    assert_equal File.join(TEST_HOME, "mine"), Config.set_notes_dir("~/mine")
    assert_equal File.join(TEST_HOME, "mine"), Config.notes_dir
    assert_equal "nvim", Config.editor
  end

  def test_set_notes_dir_creates_config_file
    Config.set_notes_dir("/srv/notes")

    assert_equal({ "notes_dir" => "/srv/notes" }, Config.load)
  end
end
