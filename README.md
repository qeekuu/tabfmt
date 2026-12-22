# tabfmt

A small command-line tool for plain-text guitar tabs, written in [Goose](https://aardappel.github.io/goose/).

It transposes chords and tab frets, and checks tab blocks for formatting mistakes.

> **Note:** this is a basic first version. It covers the core features only, see [Possible improvements](#possible-improvements).

## Build

Requires the [Goose compiler](https://github.com/aardappel/goose/releases) (tested with v2026.6), git, and gcc or clang. The first build downloads [squawk](https://github.com/qeekuu/squawk), which prints the error reports.

```
git clone https://github.com/qeekuu/tabfmt.git
cd tabfmt
goose build tabfmt.goose
```

## Usage

```
tabfmt transpose <n> <file>
tabfmt check <file>
```

### transpose

Moves chords and fret numbers by `n` semitones and prints the result. Use a negative `n` to go down.

```
./tabfmt transpose 2 examples/song.txt
```

Before:

```
[Intro]
e|-----0-------0---|-----0-------0---|
B|---1---1-------1-|---1---1-------1-|
G|-2-------2-------|-0-------0-------|
D|-----------------|-----------------|
A|-0---------------|-----------------|
E|-----------------|-3---------------|

[Verse]
Am             F
Wake up slowly, open the blinds
```

After:

```
[Intro]
e|-----2-------2---|-----2-------2---|
B|---3---3-------3-|---3---3-------3-|
G|-4-------4-------|-2-------2-------|
D|-----------------|-----------------|
A|-2---------------|-----------------|
E|-----------------|-5---------------|

[Verse]
Bm             G
Wake up slowly, open the blinds
```

If a fret would go below 0, tabfmt reports the line and prints no output.

### check

Reports tab blocks that do not have 6 strings, or whose lines differ in length.

```
$ ./tabfmt check examples/broken.txt
examples/broken.txt:3: error: length 7, expected 8
B|--1-|
^~~~~~~ this line
  examples/broken.txt:2: block starts here

examples/broken.txt:10: error: block has 5 strings, expected 6
e|--0--|
^~~~~~~~ block starts here
```

Problems are written to stderr in the same `file:line: error: message` format as the Goose compiler.

The exit code is 0 if the tab is valid, 1 if problems were found, and 2 if the file cannot be read or the arguments are wrong.

## Input format

- **Chord lines** contain only chord names, such as `Am  F#m7  G/B`.
- **Tab lines** start with a string name and a bar, such as `e|--0--3--|`.
- Everything else (lyrics, section names, headers) is left unchanged.

## Possible improvements

- List the chords used in a song
- Write flats instead of sharps (`Bb` instead of `A#`)
- Transpose the `Key:` header
- Support for bass and 7-string guitar tabs
- Read from standard input
- Automated tests

## License

MIT
