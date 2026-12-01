module ese;
import std::io;
import std::io::path;
import ese::pack;

fn int main(String[] args) {
	if (args.len < 3) {
		io::printn("Usage: ese [pack] <directory>");
		return 1;
	}

	if (args[1] == "pack") {
		return pack::pack(mem, args[2]);
	}

	return 0;
}
