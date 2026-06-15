package stream

import "../../resp"
import "../../store"
import "core:net"
import "core:sys/linux"

xrange :: proc(
	s: ^store.Storage,
	parsed: ^resp.Value,
	_: net.TCP_Socket,
	_: linux.Fd,
) -> Maybe([]u8) {
	if len(parsed.items) != 4 {
		return resp.Error("WRONG NUMBER OF ARGUMENTS")
	}

	key := parsed.items[1].str
	start_str := parsed.items[2].str
	end_str := parsed.items[3].str
	if key == "" || start_str == "" || end_str == "" {
		return nil
	}

	start: Maybe(store.StreamEntryID)
	end: Maybe(store.StreamEntryID)

	if start_str != "-" {
		start = store.entry_id_parse(start_str)
		if start == nil {
			return resp.Error("INVALID START ID")
		}
	}
	if end_str != "+" {
		end = store.entry_id_parse(end_str)
		if end == nil {
			return resp.Error("INVALID END ID")
		}
	}

	val := store.get(&s.trie, key)
	if val == nil {
		return resp.ArrayEmpty()
	}

	stream: ^store.Stream
	#partial switch &v in val.? {
	case store.Stream:
		stream = &v
	case:
		return resp.Error("WRONG TYPE")
	}

	entries := store.stream_collect_range(stream.entries, start, end)
	defer delete(entries)

	entry_items := make([dynamic][]u8)
	defer delete(entry_items)

	for entry in entries {
		id_str := store.entry_id_to_string(entry.id)
		id_enc := resp.Bulk(id_str)
		delete(id_str)

		fields_enc := resp.ConcreteArray(entry.fields)

		append(&entry_items, resp.EncodeArray([][]u8{id_enc, fields_enc}))
	}

	return resp.EncodeArray(entry_items[:])
}
