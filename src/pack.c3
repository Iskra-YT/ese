module ese::pack;
import std::io;

fn int pack(String path) {
	path::PathList? files = path::ls(mem, (path::Path) path, true);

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

		if (size < 0) {
			continue;
		}

		char[]? content = file::load_path(mem, entry);

		if (catch err = content) {
			io::printfn("Error: %s", err.description);
			return 1;
		}

		io::printfn("Content of %s:\n%s", (String)entry, (String)content);
	}

	return 0;
}