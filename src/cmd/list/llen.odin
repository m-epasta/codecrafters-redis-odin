package list

import "../../resp"
import "../../store"
import "core:net"
import "core:sys/linux"

llen :: proc(
	s: ^store.Storage,
	parsed: ^resp.Value,
	_: net.TCP_Socket,
	_: linux.Fd,
) -> Maybe([]u8) {
	if len(parsed.items) != 2 {
		return resp.Error("WRONG NUMBER OF ARGUMENTS")
	}

	key := parsed.items[1].str
	if key == "" {
		return nil
	}

	val := store.get(&s.trie, key)
	if val == nil {
		return resp.Integer(0)
	}

	list: [dynamic]string
	#partial switch &v in val.? {
	case [dynamic]string:
		list = v
	case:
		return resp.Integer(0)
	}

	return resp.Integer(len(list))
}
