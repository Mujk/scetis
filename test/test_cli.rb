# frozen_string_literal: true

require "test_helper"

class TestCLI < Scetis::TestCase
  def setup
    super
    @notes_dir = File.join(TEST_HOME, "notes")
    @seen = File.join(TEST_HOME, "seen")
  end

  def test_version
    assert_equal ["#{Scetis::VERSION}\n", ""], run_cli("version")
  end

  # show / find

  def test_show_lists_notes_and_marks_files
    seed("plain", "x")
    seed("saved", "x", is_file: 1)

    assert_equal "saved [is file]\nplain\n", run_cli("show").first
  end

  def test_find_prints_title_and_content
    seed("todo", "buy milk")

    assert_equal "todo\nbuy milk\n", run_cli("find", "TODO").first
  end

  def test_find_marks_files
    seed("todo", "buy milk", is_file: 1)

    assert_equal "todo [is file]\nbuy milk\n", run_cli("find", "todo").first
  end

  def test_missing_note_exits_with_message
    [%w[find nope], %w[edit nope], %w[delete nope], %w[file nope 1], %w[rename nope new]].each do |args|
      assert_equal "Note not found: nope\n", assert_aborts(*args), args.inspect
    end
  end

  def test_usage_errors_exit_with_failure
    assert_match(/Could not find command/, assert_aborts("bogus"))
    assert_match(/was called with no arguments/, assert_aborts("find"))
  end

  # add

  def test_add_saves_editor_content_under_lower_case_title
    editor_writes("buy milk\n")
    run_cli("add", "ToDo")

    assert_equal "buy milk\n", note("todo")["content"]
    assert_equal 0, note("todo")["is_file"]
    assert_equal "", File.read(@seen)
  end

  def test_add_rejects_titles_that_are_not_a_single_word
    editor_writes("x")

    ["two words", "tab\tbed", "line\n", ""].each do |title|
      assert_match(/Title must be a single word/, assert_aborts("add", title))
    end
    refute_path_exists @seen, "editor should not be opened"
  end

  def test_add_rejects_existing_title
    seed("todo", "original")
    editor_writes("replacement")

    assert_match(/Note already exists: todo/, assert_aborts("add", "TODO"))
    assert_equal "original", note("todo")["content"]
    refute_path_exists @seen, "editor should not be opened"
  end

  def test_add_discards_blank_content
    editor_writes(" \n\n")
    run_cli("add", "todo")

    assert_nil note("todo")
  end

  def test_add_discards_note_when_editor_does_not_save
    ENV["SCETIS_EDITOR"] = "true"
    run_cli("add", "todo")

    assert_nil note("todo")
  end

  def test_add_warns_when_editor_is_missing
    ENV["SCETIS_EDITOR"] = "/no/such/editor"

    assert_match(%r{Editor not found: /no/such/editor}, run_cli("add", "todo").last)
    assert_nil note("todo")
  end

  def test_editor_command_may_contain_arguments
    script = write_script(File.join(TEST_HOME, "my editor"), <<~SH)
      printf '%s' "$1" > "$2"
      touch -t 203001010000 "$2"
    SH
    ENV["SCETIS_EDITOR"] = "'#{script}' 'an argument'"
    run_cli("add", "todo")

    assert_equal "an argument", note("todo")["content"]
  end

  # file

  def test_file_writes_note_to_notes_dir
    seed("todo", "buy milk")
    run_cli("file", "TODO", "1")

    assert_equal "buy milk", File.read(note_file("todo"))
    assert_equal 1, note("todo")["is_file"]
  end

  def test_file_does_not_overwrite_existing_file
    seed("todo", "buy milk")
    write_note_file("todo", "precious")

    assert_match(/File already exists, not overwritten/, run_cli("file", "todo", "1").last)
    assert_equal "precious", File.read(note_file("todo"))
    assert_equal 0, note("todo")["is_file"]
  end

  def test_file_zero_unmarks_note_and_keeps_file
    seed("todo", "buy milk")
    run_cli("file", "todo", "1")
    run_cli("file", "todo", "0")

    assert_equal 0, note("todo")["is_file"]
    assert_path_exists note_file("todo")
  end

  def test_file_ignores_invalid_flag
    seed("todo", "buy milk")
    run_cli("file", "todo", "2")

    assert_equal 0, note("todo")["is_file"]
    refute_path_exists note_file("todo")
  end

  # edit

  def test_edit_updates_database_only_for_plain_notes
    seed("todo", "old")
    editor_writes("new")
    run_cli("edit", "TODO")

    assert_equal "old", File.read(@seen)
    assert_equal "new", note("todo")["content"]
    refute_path_exists note_file("todo")
  end

  def test_edit_starts_from_file_and_updates_both
    seed("todo", "stale", is_file: 1)
    write_note_file("todo", "changed on disk")
    editor_writes("new")
    run_cli("edit", "todo")

    assert_equal "changed on disk", File.read(@seen)
    assert_equal "new", note("todo")["content"]
    assert_equal "new", File.read(note_file("todo"))
  end

  def test_edit_recreates_missing_file_from_database
    seed("todo", "old", is_file: 1)
    editor_writes("new")
    run_cli("edit", "todo")

    assert_equal "old", File.read(@seen)
    assert_equal "new", File.read(note_file("todo"))
  end

  def test_edit_keeps_note_when_editor_does_not_save
    seed("todo", "old")
    ENV["SCETIS_EDITOR"] = "true"
    run_cli("edit", "todo")

    assert_equal "old", note("todo")["content"]
  end

  def test_edit_keeps_note_when_result_is_blank
    seed("todo", "old")
    editor_writes("\n")
    run_cli("edit", "todo")

    assert_equal "old", note("todo")["content"]
  end

  def test_edit_detects_save_with_unchanged_mtime
    seed("todo", "old")
    ENV["SCETIS_EDITOR"] = write_script(File.join(TEST_HOME, "editor"), <<~SH)
      touch -r "$1" '#{@seen}'
      printf new > "$1"
      touch -r '#{@seen}' "$1"
    SH
    run_cli("edit", "todo")

    assert_equal "new", note("todo")["content"]
  end

  # rename

  def test_rename_changes_title_only
    seed("todo", "buy milk")
    seed("other", "x")
    run_cli("rename", "TODO", "Shopping")

    assert_nil note("todo")
    assert_equal({ "title" => "shopping", "content" => "buy milk", "is_file" => 0 }, note("shopping"))
    assert_equal "other\nshopping\n", run_cli("show").first
  end

  def test_rename_rejects_titles_that_are_not_a_single_word
    seed("todo", "x")

    ["two words", ""].each do |title|
      assert_match(/Title must be a single word/, assert_aborts("rename", "todo", title))
    end
    refute_nil note("todo")
  end

  def test_rename_rejects_existing_title
    seed("todo", "x")
    seed("other", "y")

    %w[OTHER todo].each do |title|
      assert_match(/Note already exists: #{title.downcase}/, assert_aborts("rename", "todo", title))
    end
    assert_equal "x", note("todo")["content"]
    assert_equal "y", note("other")["content"]
  end

  def test_rename_moves_file
    seed("todo", "x", is_file: 1)
    write_note_file("todo", "changed on disk")
    run_cli("rename", "todo", "new")

    assert_equal 1, note("new")["is_file"]
    assert_equal "changed on disk", File.read(note_file("new"))
    refute_path_exists note_file("todo")
  end

  def test_rename_does_not_overwrite_existing_file
    seed("todo", "x", is_file: 1)
    write_note_file("todo", "x")
    write_note_file("new", "precious")

    assert_match(/File already exists, not overwritten/, assert_aborts("rename", "todo", "new"))
    assert_equal "precious", File.read(note_file("new"))
    assert_equal "x", File.read(note_file("todo"))
    refute_nil note("todo")
    assert_nil note("new")
  end

  def test_rename_is_undone_when_file_cannot_be_renamed
    seed("todo", "x", is_file: 1)
    write_note_file("todo", "x")
    failing = ->(*) { raise Errno::EACCES }
    original = File.method(:rename)
    silence_redefinition { File.define_singleton_method(:rename, &failing) }

    assert_match(/Could not rename file/, assert_aborts("rename", "todo", "new"))
    refute_nil note("todo")
    assert_nil note("new")
  ensure
    silence_redefinition { File.define_singleton_method(:rename, original) }
  end

  def test_rename_works_when_file_is_missing
    seed("todo", "x", is_file: 1)
    run_cli("rename", "todo", "new")

    assert_equal 1, note("new")["is_file"]
    refute_path_exists note_file("new")
  end

  def test_rename_keeps_file_when_both_titles_share_its_name
    seed("a.b", "x", is_file: 1)
    write_note_file("a-b", "x")
    run_cli("rename", "a.b", "a_b")

    refute_nil note("a_b")
    assert_path_exists note_file("a-b")
  end

  def test_rename_leaves_file_of_unmarked_note
    seed("todo", "x")
    write_note_file("todo", "x")
    run_cli("rename", "todo", "new")

    refute_nil note("new")
    assert_path_exists note_file("todo")
    refute_path_exists note_file("new")
  end

  # delete

  def test_delete_removes_only_given_note
    seed("todo", "x")
    seed("other", "x")
    run_cli("delete", "TODO")

    assert_nil note("todo")
    refute_nil note("other")
  end

  def test_database_errors_exit_with_message
    FileUtils.mkdir_p(File.dirname(Scetis::DEFAULT_DB_PATH))
    File.write(Scetis::DEFAULT_DB_PATH, "this is not a database" * 100)

    assert_match(/Database error: /, assert_aborts("show"))
  end

  private

  def run_cli(*args)
    capture_io { Scetis::CLI.start(args) }
  end

  # Runs a command that must exit with status 1 and returns its stderr.
  def assert_aborts(*args)
    _, err = capture_io do
      error = assert_raises(SystemExit) { Scetis::CLI.start(args) }

      assert_equal 1, error.status
    end
    err
  end

  # Installs an editor that records the text it was opened with in @seen and
  # replaces it. The mtime is set explicitly because Scetis uses it to detect
  # saves, and the script can finish within one filesystem timestamp tick.
  def editor_writes(content)
    replacement = File.join(TEST_HOME, "replacement")
    File.write(replacement, content)
    ENV["SCETIS_EDITOR"] = write_script(File.join(TEST_HOME, "editor"), <<~SH)
      cat "$1" > '#{@seen}'
      cat '#{replacement}' > "$1"
      touch -t 203001010000 "$1"
    SH
  end

  def silence_redefinition
    verbose = $VERBOSE
    $VERBOSE = nil
    yield
  ensure
    $VERBOSE = verbose
  end

  def with_db
    db = Scetis::DB.new(Scetis::DEFAULT_DB_PATH)
    yield db
  ensure
    db&.close
  end

  def seed(title, content, is_file: 0)
    with_db do |db|
      db.add_note(title, content)
      db.set_file(title, is_file)
    end
  end

  def note(title)
    with_db { |db| db.find_note(title) if db.note_exists?(title) }
  end

  def note_file(title)
    File.join(@notes_dir, "#{title}.txt")
  end

  def write_note_file(title, content)
    FileUtils.mkdir_p(@notes_dir)
    File.write(note_file(title), content)
  end
end
