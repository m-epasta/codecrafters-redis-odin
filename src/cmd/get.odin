package cmd

import "../resp"
import "../store"
import "core:net"
import "core:sys/linux"

get :: proc(
	s: ^store.Storage,
	parsed: ^resp.Value,
	_: net.TCP_Socket,
	_: linux.Fd,
) -> Maybe([]u8) {
	if len(parsed.items) != 2 {
		return resp.BulkNull()
	}
	key := parsed.items[1].str
	if key == "" {
		return resp.BulkNull()
	}

	val := store.get(&s.trie, key)
	if val == nil {
		return resp.BulkNull()
	}
	#partial switch &v in val.? {
	case string:
		return resp.Bulk(v)
	case:
		return resp.BulkNull()
	}
	return resp.BulkNull()
}
