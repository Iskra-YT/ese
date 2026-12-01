module ese::window;
import std::hash;
import std::collections::list;
import std::collections::map;
import std::io;

const MIN_SIZE = 8;

struct Window {
	usz size;
	ulong offset;
	uint fingerprint;
}

struct TaskData {
	list::List{long} indexes;
}

fn TaskData task(Allocator allocator, char[][] data, list::List{bool} blocked, long start_index = 0) {
	list::List{long} indexes;
	indexes.init(allocator);

	uint looked_hash = hash::crc32::hash(data[start_index]);

	foreach (i, chunk : data) {
		if (chunk.len < MIN_SIZE) {
			continue;
		}

		if (blocked[i]) {
			continue;
		}

		if (hash::crc32::hash(chunk) == looked_hash) {
			indexes.push(i);
		}
	}

	TaskData task_data = {
		.indexes = indexes
	};

	return task_data;
}

struct WindowList {
	list::List{Window} windows;
	map::HashMap{uint, char[]} fingerprints;
}

fn WindowList window(Allocator allocator, char[] data, usz size = MIN_SIZE, int depth = 0) {
	list::List{Window} windows;
	windows.init(allocator);

	char[][] chunks = explode(allocator, data, size);

	list::List{bool} blocked;
	blocked.init(allocator);
	for (usz k = 0; k < chunks.len; k++) blocked.push(false);

	foreach (i, chunk : chunks) {
		if (blocked[i]) continue;
		TaskData task_data = task(allocator, chunks, blocked, i);

		if (task_data.indexes.len() == 0) {
			Window w = {
				.size = chunk.len,
				.offset = (ulong)i * size,
				.fingerprint = hash::crc32::hash(chunk)
			};
			windows.push(w);
			blocked[i] = true;
			continue;
		}

		foreach (index : task_data.indexes) {
			Window w = {
				.size = chunks[index].len,
				.offset = (ulong)index * size,
				.fingerprint = hash::crc32::hash(chunks[index])
			};

			windows.push(w);
			blocked[index] = true;
		}
	}

	for (usz i = 0; i < (usz)windows.len(); i++) {
		for (usz j = i + 1; j < (usz)windows.len(); j++) {
			Window wi = windows[(sz)i];
			Window wj = windows[(sz)j];
			if (wi.offset > wj.offset) {
				windows[(sz)i] = wj;
				windows[(sz)j] = wi;
			}
		}
	}

	for (usz i = 0; i + 1 < (usz)windows.len();) {
		Window a = windows[(sz)i];
		Window b = windows[(sz)(i + 1)];

		if (a.fingerprint == b.fingerprint && a.offset + a.size == b.offset) {
			a.size += b.size;
			a.fingerprint = hash::crc32::hash(data[a.offset : a.size]);
			windows[(sz)i] = a;
			windows.remove_at((sz)(i + 1));
			continue;
		}

		i++;
	}

	map::HashMap{uint, char[]} fingerprints;
	fingerprints.init(allocator);

	foreach (window : windows) {
		char[] chunk = data[window.offset : window.size];
		fingerprints.set(window.fingerprint, chunk);
	}

	log_windows(windows);

	WindowList window_list = {
		.windows = windows,
		.fingerprints = fingerprints
	};

	return window_list;
}

fn char[][] explode(Allocator allocator, char[] data, usz size) {
    usz count = (data.len + size - 1) / size;

    char[][] result = alloc::alloc_array(allocator, char[], (sz)count);

    for (usz i = 0; i < count; i++) {
        usz offset = i * size;
        usz length = data.len - offset;

        if (length > size) {
            length = size;
        }

        result[i] = data[offset : length];
    }

    return result;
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