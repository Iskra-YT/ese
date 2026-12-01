module ese;
import std::io;
import std::io::path;

fn int main(String[] args) {
	if (args.len < 2) {
		io::printn("Usage: ese <directory>");
		return 1;
	}

	String dirname = args[1];
	
	path::PathList? files = path::ls(mem, (path::Path) dirname, true);

	if (catch err = files) {
		io::printfn("Error: %s", err.description);
		return 1;
	}

	foreach (entry : files) {
		long? size = path::file_size(entry);

		if (catch err = size) {
			io::printfn("Error: %s", err.description);
			return 1;
		}

		io::printfn("File: %s", (String)entry);
		io::printfn("Size: %d bytes", size);
	}

	return 0;
}
