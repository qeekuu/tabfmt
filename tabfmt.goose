import squawk from "qeekuu/squawk@v0.2.0";
import squawk.term.tty;

import std;
import os;

const SUFFIXES = ["maj", "min", "dim", "aug", "sus", "add", "m"];
const SHARPS = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"];

fn main() {
    squawk::detect_terminal();
    let a = args();

    if a.len == 4 && a[1] == "transpose" {
        run_transpose(a[2], a[3]);
    } else if a.len == 3 && a[1] == "check" {
        run_check(a[2]);
    } else {
        write_stderr("usage: tabfmt transpose <n> <file>\n       tabfmt check <file>\n");
        exit(2);
    }
}

fn run_transpose(num: u8[:], path: u8[:]) {
    var text: u8[>..] = [];
    guard read_file(path, text) else {
        squawk::fatal(str("cannot read ", path));
    }

    let n, ok = parse_int(num);
    guard ok else {
        squawk::fatal(str("cannot parse ", num));
    }

    if ends_with(text, "\n") {
        text.pop();
    }

    var result: u8[>..] = [];
    each_split(text, '\n') {
        if is_chord_line(it) {
            var out: u8[>..] = [];
            transpose_chord_line(out, it, n);
            result.append(out);
        } else if is_tab_line(it) {
            var out: u8[>..] = [];
            guard transpose_tab_line(out, it, n) else {
                squawk::fatal(str("fret below 0 in line: ", it), 1);
            }
            result.append(out);
        } else {
            result.append(it);
        }
        result.push('\n');
    };
    write_stdout(result);
}

fn run_check(path: u8[:]) {
    var text: u8[>..] = [];
    guard read_file(path, text) else {
        squawk::fatal(str("cannot read ", path));
    }

    var diags = squawk::Diagnostics { .. };
    check_tabs(diags, text);

    if diags.items.len == 0 {
        write_stderr("Tab is valid\n");
        return;
    }

    diags.emit([squawk::Source { name: path, text: text }]);
    exit(diags.exit_code());
}

fn note_len(word: u8[:], i: i64) -> i64 {
    if i >= word.len || word[i] < 'A' || word[i] > 'G' {
        return 0;
    }
    if i + 1 < word.len && (word[i + 1] == '#' || word[i + 1] == 'b') {
        return 2;
    }
    return 1;
}

fn is_chord(word: u8[:]) -> bool {
    var i = note_len(word, 0);
    if i == 0 {
        return false;
    }

    while i < word.len {
        var matched = false;

        for s in SUFFIXES {
            if starts_with(word[i..], s) {
                i += s.len;
                matched = true;
                break;
            }
        }

        if !matched && (ascii::is_digit(word[i]) || find("+-()#b", word[i..i + 1]) >= 0) {
            i++;
            matched = true;
        }

        if !matched {
            break;
        }
    }

    if i < word.len && word[i] == '/' {
        let bass = note_len(word, i + 1);
        if bass == 0 {
            return false;
        }
        i += 1 + bass;
    }

    return i == word.len;
}

fn is_chord_line(line: u8[:]) -> bool {
    let ws = words(line);
    guard ws.len > 0 else {
        return false;
    }
    for w in ws {
        if !is_chord(w) {
            return false;
        }
    }

    return true;
}

recursive fn note_index(note: u8[:]) -> i64 {
    for s, i in SHARPS {
        if note == s {
            return i;
        }
    }

    if note.len == 2 && note[1] == 'b' {
        let base = note_index(note[..1]);
        return (base - 1) % 12;
    }

    return -1;
}

fn transpose_note(note: u8[:], n: i64) -> const u8[:] {
    return SHARPS[(note_index(note) + n) % 12];
}

fn transpose_chord(out: u8[>..]&, chord: u8[:], n: i64) {
    let root = note_len(chord, 0);
    out.append(transpose_note(chord[..root], n));

    let slash = find(chord, "/");
    if slash < 0 {
        out.append(chord[root..]);
    } else {
        out.append(chord[root..slash + 1]);
        out.append(transpose_note(chord[slash + 1..], n));
    }
}

fn transpose_chord_line(out: u8[>..]&, line: u8[:], n: i64) {
    var i = 0;

    while i < line.len {
        if is_space(line[i]) {
            i++;
            continue;
        }
        let start = i;

        while i < line.len && !is_space(line[i]) {
            i++;
        }

        if out.len > 0 && out.len >= start {
            out.push(line[start - 1]);
        }

        while out.len < start {
            if is_space(line[out.len]) {
                out.push(line[out.len]);
            } else {
                out.push(' ');
            }
        }
        transpose_chord(out, line[start..i], n);
    }

    if ends_with(line, "\r") {
        out.push('\r');
    }
}

fn is_tab_line(line: u8[:]) -> bool {
    if line.len >= 2 && (line[0] == 'e' || (line[0] >= 'A' && line[0] <= 'G')) && line[1] == '|' {
        return true;
    }
    return false;
}

fn transpose_tab_line(out: u8[>..]&, line: u8[:], n: i64) -> bool {
    var i = 0;

    while i < line.len {
        if !ascii::is_digit(line[i]) {
            out.push(line[i]);
            i++;
            continue;
        }
        let start = i;

        while i < line.len && ascii::is_digit(line[i]) {
            i++;
        }

        let fret, ok = parse_int(line[start..i]);
        if !ok || fret + n < 0 {
            return false;
        }
        format(out, fret + n);

        while out.len > i && i < line.len && line[i] == '-' {
            i++;
        }
        while out.len < i {
            out.push('-');
        }
    }

    return true;
}

fn check_tabs(diags: squawk::Diagnostics&, text: u8[:]) {
    var lnr = 0;
    var strings = 0;
    var first_nr = 0;
    var first_len = 0;

    each_split(text, '\n') {
        lnr++;
        if is_tab_line(it) {
            if strings == 0 {
                first_nr = lnr;
                first_len = it.len;
            } else if it.len != first_len {
                diags.error(squawk::Diagnostic {
                    message: str("length ", it.len, ", expected ", first_len),
                    labels: [
                        squawk::at_line(lnr, "this line"),
                        squawk::at_line(first_nr, "block starts here", false),
                    ],
                });
            }
            strings++;
        } else {
            if strings != 0 && strings != 6 {
                diags.error(squawk::Diagnostic {
                    message: str("block has ", strings, " strings, expected 6"),
                    labels:  [squawk::at_line(first_nr, "block starts here")],
                });
            }
            strings = 0;
        }
    };
    if strings != 0 && strings != 6 {
        diags.error(squawk::Diagnostic {
            message: str("block has ", strings, " strings, expected 6"),
            labels:  [squawk::at_line(first_nr, "block starts here")],
        });
    }
}
