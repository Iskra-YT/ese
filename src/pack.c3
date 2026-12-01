module ese::pack;
import std::io;
import ese::window;

fn int pack(Allocator allocator, String path) {
	path::PathList? files = path::ls(mem, (path::Path) path, no_dirs: true, relative: false);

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

		window::window(allocator, content);
	}

	return 0;
}