module ese::pack;
import std::io;
import std::collections::list;
import std::collections::map;
import ese::window;
import ese::save;

fn int pack(Allocator allocator, String path) {
	path::PathList? files = path::ls(mem, (path::Path) path, no_dirs: true, relative: false);

	if (catch err = files) {
		io::printfn("Error: %s", err.description);
		return 1;
	}

	list::List{window::Window} global_windows;
	global_windows.init(allocator);
	map::HashMap{uint, char[]} global_fingerprints;
	global_fingerprints.init(allocator);
	map::HashMap{uint, uint} fingerprint_to_index;
	fingerprint_to_index.init(allocator);

	list::List{save::FileEntry} file_entries;
	file_entries.init(allocator);

	foreach (entry : files) {
		long? fsize = path::file_size(entry);
		if (catch err = fsize) {
			io::printfn("Error: %s", err.description);
			return 1;
		}
		if (fsize < 0) continue;

		char[]? content = file::load_path(allocator, entry);
		if (catch err = content) {
			io::printfn("Error: %s", err.description);
			return 1;
		}

		window::WindowList wl = window::window(allocator, content);

		save::FileEntry fe;
		fe.name = (String)entry;
		fe.sequence.init(allocator);

		foreach (w : wl.windows) {
			uint idx;
			if (fingerprint_to_index.has_key(w.fingerprint)) {
				idx = fingerprint_to_index[w.fingerprint]!!;
			} else {
				idx = (uint)global_windows.len();
				fingerprint_to_index[w.fingerprint] = idx;
				global_windows.push(w);
				// store data for this fingerprint
				char[]? data = wl.fingerprints.get(w.fingerprint);
				if (try d = data) {
					global_fingerprints[w.fingerprint] = d;
				}
			}
			fe.sequence.push(idx);
		}

		file_entries.push(fe);
	}

	String out_path = "out.ese";
	if (catch err = save::save(allocator, global_windows, global_fingerprints, file_entries, out_path)) {
		io::printfn("Error: %s", err.description);
		return 1;
	}

	io::printfn("Wrote %s", out_path);
	return 0;
}
