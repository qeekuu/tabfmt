import std;
import os;

const SUFFIXES = ["maj", "min", "dim", "aug", "sus", "add", "m"];
const SHARPS = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"];

fn main() {
	let a = args();

	guard a.len > 1 else {
		write_stderr("usage: tabfmt <file>\n");
		exit(2);
	}

	var text: u8[>..] = [];
	guard read_file(a[1], text) else {
	  write_stderr(str("cannot read ", a[1], "\n"));
    exit(1);
	}

	var n = 0;
	each_split(text, '\n') {
		n++;
		print(n, ": ", it);
	};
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
	guard ws.len > 0 else{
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
		return (base -1) % 12;	
	}

	return -1;
}
