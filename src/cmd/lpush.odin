package cmd

import "../resp"
import "../store"
import "core:net"
import "core:strings"
import "core:sys/linux"

lpush :: proc(
	s: ^store.Storage,
	parsed: ^resp.Value,
	_: net.TCP_Socket,
	_: linux.Fd,
) -> Maybe([]u8) {
	if len(parsed.items) < 3 {
		return nil
	}

	key := strings.clone(parsed.items[1].str)
	if key == "" {
		return nil
	}

	existing := store.get(&s.trie, key)
	list: [dynamic]string
	if existing != nil {
		#partial switch &v in existing.? {
		// TODO:
		case:
			list = make([dynamic]string)
		case [dynamic]string:
			list = v
		}
	} else {
		list = make([dynamic]string)
	}

	for i := 2; i < len(parsed.items); i += 1 {
		inject_at(&list, 0, strings.clone(parsed.items[i].str))
	}

	store.insert(s, key, list, 0)

	return resp.Integer(len(list))
}
