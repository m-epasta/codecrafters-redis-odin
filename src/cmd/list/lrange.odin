package list

import "../../resp"
import "../../store"
import "core:net"
import "core:sys/linux"

lrange :: proc(
	s: ^store.Storage,
	parsed: ^resp.Value,
	_: net.TCP_Socket,
	_: linux.Fd,
) -> Maybe([]u8) {
	if len(parsed.items) != 4 {
		return resp.Error("WRONG NUMBER OF ARGUMENTS")
	}

	key := parsed.items[1].str
	start := parsed.items[2].str
	end := parsed.items[3].str

	if key == "" || start == "" || end == "" {
		return nil
	}

	val := store.get(&s.trie, key)
	if val == nil {
		return resp.ArrayEmpty()
	}

	#partial switch &v in val.? {
	case:
		return resp.ArrayEmpty()
	case [dynamic]string:
		return resp.Array(v, start, end)
	}

	return nil
}
