package stream

import "../../resp"
import "../../store"
import "core:net"
import "core:strconv"
import "core:strings"
import "core:sys/linux"
import "core:time"

xread :: proc(
	s: ^store.Storage,
	parsed: ^resp.Value,
	client: net.TCP_Socket,
	epfd: linux.Fd,
) -> Maybe([]u8) {
	if len(parsed.items) < 4 {
		return resp.Error("UNSUPPORTED OR INVALID COMMAND")
	}

	it := strings.to_lower(parsed.items[1].str)

	if it == "block" {
		return read_block(s, parsed, client, epfd)
	}

	if it == "streams" {
		return read_multiple(s, parsed)
	}

	return read_start_ex(s, parsed)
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
		str := parsed.items[split].str
		if str == "$" {
			break
		}
		id := store.entry_id_parse(str)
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

		entry_id: store.StreamEntryID
		if id_str == "$" {
			if stream.last_id != nil {
				entry_id = stream.last_id^
			} else {
				continue
			}
		} else {
			parsed_id, ok := store.entry_id_parse(id_str).?
			if !ok {
				continue
			}
			entry_id = parsed_id
		}

		entries := store.stream_collect_range(stream.entries, entry_id, nil)

		entry_items := make([dynamic][]u8)

		for entry in entries {
			if entry.id.timestamp == entry_id.timestamp && entry.id.seq == entry_id.seq {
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

read_block :: proc(
	s: ^store.Storage,
	parsed: ^resp.Value,
	client: net.TCP_Socket,
	epfd: linux.Fd,
) -> Maybe([]u8) {
	timeout := parsed.items[2].str
	if timeout == "" {
		return nil
	}

	ftimeout, fok := strconv.parse_f64(timeout)
	if !fok {
		return resp.Error("INVALID TIMEOUT")
	}

	split := 4
	for ; split < len(parsed.items); split += 1 {
		str := parsed.items[split].str
		if str == "$" {
			break
		}
		id := store.entry_id_parse(str)
		if id != nil {
			break
		}
	}

	key_count := split - 4
	if key_count == 0 {
		return resp.Error("NO KEYS SPECIFIED")
	}

	result_items := make([dynamic][]u8)
	defer delete(result_items)

	for j := 0; j < key_count; j += 1 {
		key := parsed.items[4 + j].str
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

		entry_id: store.StreamEntryID
		if id_str == "$" {
			if stream.last_id != nil {
				entry_id = stream.last_id^
			} else {
				continue
			}
		} else {
			parsed_id, ok := store.entry_id_parse(id_str).?
			if !ok {
				continue
			}
			entry_id = parsed_id
		}

		entries := store.stream_collect_range(stream.entries, entry_id, nil)

		entry_items := make([dynamic][]u8)

		for entry in entries {
			if entry.id.timestamp == entry_id.timestamp && entry.id.seq == entry_id.seq {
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

	if len(result_items) > 0 {
		return resp.EncodeArray(result_items[:])
	}

	now_ms := time.time_to_unix_nano(time.now()) / 1_000_000
	deadline: i64 = 0
	if ftimeout > 0 {
		deadline = now_ms + i64(ftimeout)
	}

	keys := make([dynamic]string)
	ids := make([dynamic]string)
	for j := 0; j < key_count; j += 1 {
		key := parsed.items[4 + j].str
		append(&keys, strings.clone(key))
		id_str := parsed.items[split + j].str
		if id_str == "$" {
			val := store.get(&s.trie, key)
			resolved := "0-0"
			if val != nil {
				#partial switch &v in val.? {
				case store.Stream:
					if v.last_id != nil {
						resolved = store.entry_id_to_string(v.last_id^)
					}
				}
			}
			append(&ids, resolved)
		} else {
			append(&ids, strings.clone(id_str))
		}
	}

	store.block_client(s, cast(i64)client, cast(i64)epfd, keys, ids, deadline)
	linux.epoll_ctl(epfd, .DEL, linux.Fd(client), nil)

	return nil
}
