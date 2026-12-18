# tabfmt

A small command-line tool for plain-text guitar tabs, written in [Goose](https://aardappel.github.io/goose/).

It can transpose chords and tab frets, list the chords used in a song, and check tab blocks for formatting mistakes.

## Build

Requires the [Goose compiler](https://github.com/aardappel/goose/releases) and gcc or clang.

```
goose build tabfmt.goose
./tabfmt --help
```

## License

MIT
