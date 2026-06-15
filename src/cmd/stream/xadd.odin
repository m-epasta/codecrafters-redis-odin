package stream

import "../../resp"
import "../../store"
import "core:net"
import "core:strings"
import "core:sys/linux"
import "core:time"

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

	existing := store.get(&s.trie, key)
	entries: ^store.StreamTrie
	stream: ^store.Stream

	if existing != nil {
		#partial switch &v in existing.? {
		case store.Stream:
			entries = v.entries
			stream = &v
		case:
			return resp.Error("WRONG TYPE")
		}
	} else {
		new_stream := store.mkStream()
		entries = new_stream.entries
		stream = new_stream
	}

	fields := make([dynamic]string)
	for i := 3; i < length; i += 1 {
		append(&fields, strings.clone(parsed.items[i].str))
	}

	parsed_id, ok := store.entry_id_parse(id).?
	if !ok {
		return resp.Error("INVALID ID")
	}

	if strings.has_suffix(id, "-*") {
		gen_seq(stream.last_id, &parsed_id)
	}

	if id == "*" {
		gen_tz(&parsed_id)
		gen_seq(stream.last_id, &parsed_id)
	}

	if parsed_id.timestamp == 0 && parsed_id.seq == 0 {
		return resp.Error("The ID specified in XADD must be greater than 0-0")
	} else if stream.last_id != nil && !store.validate_entryID(stream.last_id^, parsed_id) {
		return resp.Error(
			"The ID specified in XADD is equal or smaller than the target stream top item",
		)
	}

	store.stream_insert(entries, parsed_id, fields)

	if stream.last_id == nil {
		stream.last_id = new(store.StreamEntryID)
	}
	stream.last_id^ = parsed_id

	if existing == nil {
		store.insert(s, key, stream^, 0)
	}

	return resp.Bulk(store.entry_id_to_string(parsed_id))
}

gen_tz :: proc(parsed_id: ^store.StreamEntryID) {
	tz := time.time_to_unix(time.now()) * 1000
	parsed_id.timestamp = cast(u64)tz
}

gen_seq :: proc(last_id, parsed_id: ^store.StreamEntryID) {
	if last_id != nil && last_id.timestamp == parsed_id.timestamp {
		parsed_id.seq = last_id.seq + 1
	} else if parsed_id.timestamp == 0 {
		parsed_id.seq = 1
	} else {
		parsed_id.seq = 0
	}
}
