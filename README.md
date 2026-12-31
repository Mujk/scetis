# Scetis
Scetis is a hybrid note manager combining SQLite and plain text. While all notes are stored in a database, specific notes can also be saved as plain-text files

## Build from source
Requires Ruby >= 3.2 and a terminal editor.

```sh
git clone https://github.com/Mujk/scetis.git
cd scetis
gem build scetis.gemspec
gem install ./scetis-*.gem
scetis help
```

## Usage
Notes are identified by their title, which must be a single unique word. Titles are always saved in lower case.

```
Commands:
  scetis add TITLE               # new note, TITLE must be a single unique word
  scetis delete TITLE            # Delete note
  scetis edit TITLE              # edit note
  scetis file TITLE (0 | 1)      # save note as file in ~/notes (1) or not (0)
  scetis find TITLE              # find note
  scetis help [COMMAND]          # Describe available commands or one specific command
  scetis rename TITLE NEW_TITLE  # rename note, NEW_TITLE must be a single unique word
  scetis show                    # show all notes
  scetis tree                    # Print a tree of all available commands
  scetis version                 # show version
```

## Configs
The config can be found in `~/.config/scetis/config.yml`
### Environment variables
`SCETIS_EDITOR` sets prefered editor \
`SCETIS_NOTES_DIR` sets dir where plain text notes are saved
### notes dir
By default plain text notes get saved in ~/notes
### Editor
The default editor is `nano`
### config.yml
```yaml
notes_dir: /path/to/notes
editor: nvim
```
## Shell integration (fzf)

An optional POSIX wrapper script is provided in `contrib/scetis-fzf` to fuzzy-search notes with `fzf`, opening the selected note in `scetis edit` or creating a new one with `scetis add` if nothing matches.

Requires `fzf`.

### Install

Copy the script to a directory in your `$PATH` and make it executable:

```sh
mkdir -p ~/.local/bin
install -m 755 contrib/scetis-fzf ~/.local/bin/scetis-fzf
```
