module ese::save;
import ese::window;
import std::collections::list;
import std::collections::map;
import std::io;

struct FileEntry {
	String name;
	list::List{uint} sequence;
}

fn void push_u16_le(list::List{char}* data, ushort value) {
	for (int i = 0; i < 2; i++) {
		data.push((char)(value & 0xFF));
		value >>= 8;
	}
}

fn void push_u32_le(list::List{char}* data, uint value) {
	for (int i = 0; i < 4; i++) {
		data.push((char)(value & 0xFF));
		value >>= 8;
	}
}

fn void push_u64_le(list::List{char}* data, ulong value) {
	for (int i = 0; i < 8; i++) {
		data.push((char)(value & 0xFF));
		value >>= 8;
	}
}

fn void patch_u64_le(list::List{char}* data, usz offset, ulong value) {
	for (int i = 0; i < 8; i++) {
		(*data)[(sz)(offset + (usz)i)] = (char)(value & 0xFF);
		value >>= 8;
	}
}

fn void align16(list::List{char}* data) {
	while (data.len() % 16 != 0) {
		data.push((char)0);
	}
}

fn void push_bytes(list::List{char}* data, char[] bytes) {
	foreach (b : bytes) data.push(b);
}

fn list::List{char} build(
	Allocator allocator,
	list::List{window::Window} windows,
	map::HashMap{uint, char[]} fingerprints,
	list::List{FileEntry} files
) {
	list::List{char} out;
	out.init(allocator);

	// HEADER
	out.push('E'); out.push('S'); out.push('E');
	out.push((char)0x00); // VERSION_MAJOR
	out.push((char)0x01); // VERSION_MINOR
	push_u64_le(&out, (ulong)windows.len());
	push_u32_le(&out, 0); // RESERVED

	// WINDOW_TABLE
	list::List{usz} window_offset_pos;
	window_offset_pos.init(allocator);
	list::List{usz} window_size_pos;
	window_size_pos.init(allocator);

	foreach (w : windows) {
		usz off_pos = (usz)out.len();
		push_u64_le(&out, 0); // OFFSET placeholder
		window_offset_pos.push(off_pos);

		usz size_pos = (usz)out.len();
		push_u64_le(&out, 0); // SIZE placeholder
		window_size_pos.push(size_pos);

		push_u64_le(&out, (ulong)w.fingerprint);
		push_u64_le(&out, 0); // RESERVED
	}

	// FILES_TABLE
	push_u64_le(&out, (ulong)files.len());
	push_u64_le(&out, 0); // RESERVED

	list::List{usz} file_offset_pos;
	file_offset_pos.init(allocator);
	foreach (f : files) {
		push_u64_le(&out, 0); // RESERVED
		usz foff_pos = (usz)out.len();
		push_u64_le(&out, 0); // OFFSET placeholder
		file_offset_pos.push(foff_pos);

		push_u16_le(&out, (ushort)f.name.len);
		push_bytes(&out, f.name);
		align16(&out);
	}

	// DATA: WINDOW_DATA
	foreach (i, w : windows) {
		align16(&out);
		usz data_offset = (usz)out.len();
		char[]? data = fingerprints.get(w.fingerprint);
		if (catch err = data) {
			patch_u64_le(&out, window_offset_pos[(sz)i], (ulong)data_offset);
			patch_u64_le(&out, window_size_pos[(sz)i], 0);
			continue;
		}
		push_bytes(&out, data);
		patch_u64_le(&out, window_offset_pos[(sz)i], (ulong)data_offset);
		patch_u64_le(&out, window_size_pos[(sz)i], (ulong)data.len);
	}

	align16(&out);

	// SEQUENCE_DATA
	foreach (i, f : files) {
		usz seq_offset = (usz)out.len();
		patch_u64_le(&out, file_offset_pos[(sz)i], (ulong)seq_offset);
		foreach (idx : f.sequence) {
			push_u32_le(&out, idx);
		}
		align16(&out);
	}

	return out;
}

fn void? save(
	Allocator allocator,
	list::List{window::Window} windows,
	map::HashMap{uint, char[]} fingerprints,
	list::List{FileEntry} files,
	String out_path
) {
	list::List{char} data = build(allocator, windows, fingerprints, files);
	file::save(out_path, data.to_array(allocator))!;
}
