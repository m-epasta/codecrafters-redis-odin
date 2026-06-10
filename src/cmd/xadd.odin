package cmd

import "../resp"
import "../store"
import "core:net"
import "core:strings"
import "core:sys/linux"

xadd :: proc(
	s: ^store.Storage,
	parsed: ^resp.Value,
	_: net.TCP_Socket,
	_: linux.Fd,
) -> Maybe([]u8) {
	length := len(parsed.items)

	if length < 3 {
		return resp.Error("WRONG NUMBERS OF ARGUMENTS")
	}

	key := strings.clone(parsed.items[1].str)
	id := strings.clone(parsed.items[2].str)

	if key == "" || id == "" {
		return nil
	}

	parsed_id, ok := store.entry_id_parse(id).?
	if !ok {
		return resp.Error("INVALID ID")
	}

	existing := store.get(&s.trie, key)
	entries: ^store.StreamTrie

	if existing != nil {
		#partial switch &v in existing.? {
		case store.Stream:
			entries = v.entries
		case:
			return resp.Error("WRONG TYPE")
		}
	} else {
		stream := store.mkStream()
		entries = stream.entries
		store.insert(s, key, stream^, 0)
	}

	fields := make([dynamic]string)
	for i := 3; i < length; i += 1 {
		append(&fields, strings.clone(parsed.items[i].str))
	}

	store.stream_insert(entries, parsed_id, fields)

	return resp.Bulk(store.entry_id_to_string(parsed_id))
}
