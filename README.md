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
