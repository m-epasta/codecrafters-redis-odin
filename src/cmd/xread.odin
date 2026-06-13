package cmd

import "../resp"
import "../store"
import "core:net"
import "core:strings"
import "core:sys/linux"

xread :: proc(
	s: ^store.Storage,
	parsed: ^resp.Value,
	_: net.TCP_Socket,
	_: linux.Fd,
) -> Maybe([]u8) {
	switch len(parsed.items) {
	case 4:
		it := strings.to_lower(parsed.items[1].str)
		if it == "streams" {
			return read_start_ex(s, parsed)
		}
		return resp.Error("EXPECTED STREAMS KEYWORD AFTER COMMAND")
	case 5 ..= max(int):
		it := strings.to_lower(parsed.items[1].str)
		if it == "streams" {
			return read_multiple(s, parsed)
		}
		return resp.Error("EXPECTED XREAD KEYWORD AFTER COMMAND")
	case:
		return resp.Error("UNSUPPORTED OR INVALID COMMAND")
	}

	return nil
}

read_start_ex :: proc(s: ^store.Storage, parsed: ^resp.Value) -> Maybe([]u8) {
	key := parsed.items[2].str
	id_str := parsed.items[3].str
	if key == "" {
		return nil
	}

	if id_str == "" {
		return nil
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

	start_id, ok := store.entry_id_parse(id_str).?
	if !ok {
		return resp.Error("INVALID ID")
	}

	entries := store.stream_collect_range(stream.entries, start_id, nil)
	defer delete(entries)

	entry_items := make([dynamic][]u8)
	defer delete(entry_items)

	for entry in entries {
		if entry.id.timestamp == start_id.timestamp && entry.id.seq == start_id.seq {
			continue
		}
		id_str := store.entry_id_to_string(entry.id)
		id_enc := resp.Bulk(id_str)
		delete(id_str)
		fields_enc := resp.ConcreteArray(entry.fields)
		append(&entry_items, resp.EncodeArray([][]u8{id_enc, fields_enc}))
	}

	key_enc := resp.Bulk(key)
	entries_enc := resp.EncodeArray(entry_items[:])
	stream_enc := resp.EncodeArray([][]u8{key_enc, entries_enc})

	return resp.EncodeArray([][]u8{stream_enc})
}

read_multiple :: proc(s: ^store.Storage, parsed: ^resp.Value) -> Maybe([]u8) {
	split := 2
	for ; split < len(parsed.items); split += 1 {
		id := store.entry_id_parse(parsed.items[split].str)
		if id != nil {
			break
		}
	}

	key_count := split - 2
	if key_count == 0 {
		return resp.Error("NO KEYS SPECIFIED")
	}

	result_items := make([dynamic][]u8)
	defer delete(result_items)

	for j := 0; j < key_count; j += 1 {
		key := parsed.items[2 + j].str
		id_str := parsed.items[split + j].str

		val := store.get(&s.trie, key)
		if val == nil {
			continue
		}

		stream: ^store.Stream
		#partial switch &v in val.? {
		case store.Stream:
			stream = &v
		case:
			continue
		}

		id, ok := store.entry_id_parse(id_str).?
		if !ok {
			continue
		}

		entries := store.stream_collect_range(stream.entries, id, nil)

		entry_items := make([dynamic][]u8)

		for entry in entries {
			if entry.id.timestamp == id.timestamp && entry.id.seq == id.seq {
				continue
			}
			eid_str := store.entry_id_to_string(entry.id)
			id_enc := resp.Bulk(eid_str)
			delete(eid_str)
			fields_enc := resp.ConcreteArray(entry.fields)
			append(&entry_items, resp.EncodeArray([][]u8{id_enc, fields_enc}))
		}

		delete(entries)

		if len(entry_items) > 0 {
			key_enc := resp.Bulk(key)
			entries_enc := resp.EncodeArray(entry_items[:])
			stream_enc := resp.EncodeArray([][]u8{key_enc, entries_enc})
			append(&result_items, stream_enc)
		}
		delete(entry_items)
	}

	if len(result_items) == 0 {
		return resp.NullArray()
	}
	return resp.EncodeArray(result_items[:])
}
