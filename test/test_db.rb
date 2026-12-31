# frozen_string_literal: true

require "test_helper"

class TestDB < Scetis::TestCase
  def setup
    super
    @path = File.join(TEST_HOME, "nested", "dir", "test.db")
    @db = Scetis::DB.new(@path)
  end

  def teardown
    @db.close
  end

  def test_creates_database_and_parent_directories
    assert_path_exists @path
    assert_empty @db.all_notes
  end

  def test_add_and_find_note
    @db.add_note("todo", "buy milk\n")

    assert_equal({ "title" => "todo", "content" => "buy milk\n", "is_file" => 0 }, @db.find_note("todo"))
  end

  def test_sql_in_values_is_stored_literally
    text = "'); DROP TABLE notes; --"
    @db.add_note(text, text)

    assert_equal text, @db.find_note(text)["content"]
  end

  def test_titles_are_unique
    @db.add_note("todo", "first")

    assert_raises(SQLite3::ConstraintException) { @db.add_note("todo", "second") }
    assert_equal "first", @db.find_note("todo")["content"]
  end

  def test_all_notes_lists_newest_first
    %w[one two three].each { |title| @db.add_note(title, "x") }

    assert_equal(%w[three two one], @db.all_notes.map { |note| note["title"] })
  end

  def test_note_exists
    @db.add_note("todo", "x")

    assert @db.note_exists?("todo")
    refute @db.note_exists?("other")
  end

  def test_update_content_only_changes_given_note
    @db.add_note("one", "old")
    @db.add_note("two", "old")
    @db.update_content("one", "new")

    assert_equal "new", @db.find_note("one")["content"]
    assert_equal "old", @db.find_note("two")["content"]
  end

  def test_set_file_only_changes_given_note
    @db.add_note("one", "x")
    @db.add_note("two", "x")
    @db.set_file("one", 1)

    assert_equal 1, @db.find_note("one")["is_file"]
    assert_equal 0, @db.find_note("two")["is_file"]

    @db.set_file("one", 0)

    assert_equal 0, @db.find_note("one")["is_file"]
  end

  def test_rename_only_changes_given_note
    @db.add_note("one", "x")
    @db.add_note("two", "y")
    @db.rename_note("one", "three")

    assert_equal(%w[two three], @db.all_notes.map { |note| note["title"] })
    assert_equal "x", @db.find_note("three")["content"]
  end

  def test_rename_is_rolled_back_when_block_raises
    @db.add_note("one", "x")

    assert_raises(Scetis::Error) { @db.rename_note("one", "two") { raise Scetis::Error, "failed" } }
    assert @db.note_exists?("one")
    refute @db.note_exists?("two")
  end

  def test_delete_only_removes_given_note
    @db.add_note("one", "x")
    @db.add_note("two", "x")
    @db.delete_note("one")

    refute @db.note_exists?("one")
    assert @db.note_exists?("two")
  end

  def test_missing_notes_raise
    error = assert_raises(Scetis::Error) { @db.find_note("nope") }

    assert_equal "Note not found: nope", error.message
    assert_raises(Scetis::Error) { @db.delete_note("nope") }
    assert_raises(Scetis::Error) { @db.rename_note("nope", "new") }
  end

  def test_notes_survive_reopening
    @db.add_note("todo", "x")
    @db.close
    @db = Scetis::DB.new(@path)

    assert_equal "x", @db.find_note("todo")["content"]
  end
end
