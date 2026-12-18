import std;
import os;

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
