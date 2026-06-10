package cmd

import "../resp"
import "../store"
import "core:net"
import "core:strings"
import "core:sys/linux"

typ :: proc(
	s: ^store.Storage,
	parsed: ^resp.Value,
	_: net.TCP_Socket,
	_: linux.Fd,
) -> Maybe([]u8) {
	if len(parsed.items) != 2 {
		return resp.Error("WRONG NUMBER OF ARGUMENTS")
	}

	key := strings.clone(parsed.items[1].str)
	if key == "" {
		return nil
	}

	val := store.get(&s.trie, key)
	if val == nil {
		return resp.Simple("none")
	}

	switch &v in val.? {
	case string:
		return resp.Simple("string")
	case [dynamic]string:
		return resp.Simple("list")
	case store.Stream:
		return resp.Simple("stream")
	}

	return resp.Simple("none")
}
