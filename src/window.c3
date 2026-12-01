module ese::window;
import std::hash;
import std::collections::list;
import std::io;

const MAX_SIZE = 2_147_483_648;
const MIN_SIZE = 2;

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

fn list::List{Window} window(Allocator allocator, char[] data, usz size = MIN_SIZE, int depth = 0) {
	list::List{Window} windows;
	windows.init(allocator);

	char[][] chunks = explode(allocator, data, size);

	list::List{bool} blocked;
	blocked.init(allocator);

	foreach (i, chunk : chunks) {
		TaskData task_data = task(allocator, chunks, blocked, i);

		foreach (index : task_data.indexes) {
			Window w = {
				.size = chunk.len,
				.offset = (ulong)index * size,
				.fingerprint = hash::crc32::hash(chunk)
			};
			
			windows.push(w);

			blocked[index] = true;
		}
	}

	log_windows(windows);

	return windows;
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