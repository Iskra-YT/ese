module ese::window;
import std::hash;
import std::collections::list;
import std::io;

const STARTING_SIZE = 2_147_483_648;
const MINIMUM_SIZE = 16;

struct Window {
	usz size;
	ulong offset;
	uint fingerprint;
}

fn list::List{Window} window(Allocator allocator, char[] data, usz size = STARTING_SIZE, int depth = 0) {
	list::List{Window} windows;
	windows.init(allocator);

	while (size > 16) {
		io::printfn("Current window size: %d", size);
		if (data.len < size) {
			size /= 2;
			continue;
		}

		ulong offset = 0;

		while (offset + size <= data.len) {
			io::printfn("Processing window at offset %d", offset);
			char[] current_window = data[offset : size];
			uint fingerprint = hash::crc32::hash(current_window);

			if (isOcupied(windows, offset, size)) {
				io::printfn("Window at offset %d with size %d is already occupied. Skipping.", offset, size);
				offset += size;
				continue;
			}

			if (depth == 0) {
				list::List{Window} similar = window(allocator, data, size, depth + 1);
				foreach (w : similar) {
					if (w.fingerprint == fingerprint && w.offset != offset) {
						io::printfn("Found similar window at offset %d with size %d", w.offset, w.size);
					}
				}
			}

			Window window = {size, offset, fingerprint};
			windows.push(window);
			offset += size;
		}

		size /= 2;
	}

	log_windows(windows);

	return windows;
}

fn bool isOcupied(list::List{Window} windows, ulong offset, usz size) {
	foreach (Window window : windows) {
		if (offset < window.offset + window.size && offset + size > window.offset) {
			return true;
		}
	}
	return false;
}

fn void log_windows(list::List{Window} windows) {
    foreach (Window window : windows) {
        io::printfn(
            "Window { size: %d, offset: %d, fingerprint: %d }",
            window.size,
            window.offset,
            window.fingerprint
        );
    }
}