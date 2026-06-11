package store

import "core:fmt"
import "core:strconv"
import "core:strings"

StreamTrie :: struct {
	children: map[byte]^StreamNode,
}

StreamNode :: struct {
	entry:  ^StreamEntry,
	subptr: ^StreamTrie,
}

Stream :: struct {
	entries: ^StreamTrie,
	last_id: ^StreamEntryID,
	count:   u64,
}

StreamEntry :: struct {
	id:     StreamEntryID,
	fields: [dynamic]string,
}

StreamEntryID :: struct {
	timestamp: u64,
	seq:       u64,
}

mkStreamTrie :: proc() -> ^StreamTrie {
	t := new(StreamTrie)
	t.children = make(map[byte]^StreamNode)
	return t
}

mkStream :: proc() -> ^Stream {
	s := new(Stream)
	s.entries = mkStreamTrie()
	return s
}

encode_key :: proc(id: StreamEntryID) -> [16]byte {
	key: [16]byte
	ts := id.timestamp
	seq := id.seq
	key[0] = byte(ts >> 56)
	key[1] = byte(ts >> 48)
	key[2] = byte(ts >> 40)
	key[3] = byte(ts >> 32)
	key[4] = byte(ts >> 24)
	key[5] = byte(ts >> 16)
	key[6] = byte(ts >> 8)
	key[7] = byte(ts)
	key[8] = byte(seq >> 56)
	key[9] = byte(seq >> 48)
	key[10] = byte(seq >> 40)
	key[11] = byte(seq >> 32)
	key[12] = byte(seq >> 24)
	key[13] = byte(seq >> 16)
	key[14] = byte(seq >> 8)
	key[15] = byte(seq)
	return key
}

stream_insert :: proc(trie: ^StreamTrie, id: StreamEntryID, fields: [dynamic]string) {
	key := encode_key(id)
	curr := trie

	for i := 0; i < 16; i += 1 {
		b := key[i]
		node, ok := curr.children[b]
		if !ok {
			node = new(StreamNode)
			node.entry = new(StreamEntry)
			node.subptr = new(StreamTrie)
			node.subptr.children = make(map[byte]^StreamNode)
			curr.children[b] = node
		}
		if i == 15 {
			node.entry.id = id
			node.entry.fields = fields
			return
		}
		curr = node.subptr
	}
}

stream_get :: proc(trie: ^StreamTrie, id: StreamEntryID) -> Maybe(^[dynamic]string) {
	key := encode_key(id)
	curr := trie

	for i := 0; i < 16; i += 1 {
		node, ok := curr.children[key[i]]
		if !ok {
			return nil
		}
		if i == 15 {
			return &node.entry.fields
		}
		curr = node.subptr
	}
	return nil
}

stream_collect_range :: proc(
	trie: ^StreamTrie,
	start, end: Maybe(StreamEntryID),
) -> [dynamic]StreamEntry {
	result: [dynamic]StreamEntry

	start_key: Maybe([16]byte)
	end_key: Maybe([16]byte)
	if s, ok := start.?; ok {
		sk := encode_key(s)
		start_key = sk
	}
	if e, ok := end.?; ok {
		ek := encode_key(e)
		end_key = ek
	}

	stream_collect_visit(trie, start_key, end_key, 0, &result)
	return result
}

stream_collect_visit :: proc(
	trie: ^StreamTrie,
	start, end: Maybe([16]byte),
	depth: int,
	result: ^[dynamic]StreamEntry,
) {
	if trie == nil {
		return
	}

	byte_keys := make([dynamic]byte, len(trie.children))
	i := 0
	for k in trie.children {
		byte_keys[i] = k
		i += 1
	}
	{
		n := len(byte_keys)
		for i in 0 ..< n {
			for j in i + 1 ..< n {
				if byte_keys[i] > byte_keys[j] {
					byte_keys[i], byte_keys[j] = byte_keys[j], byte_keys[i]
				}
			}
		}
	}
	defer delete(byte_keys)

	start_key := start
	end_key := end

	for b in byte_keys {
		if start_key != nil {
			s := start_key.?
			if b < s[depth] {
				continue
			}
			if b > s[depth] {
				start_key = nil
			}
		}

		if end_key != nil {
			e := end_key.?
			if b > e[depth] {
				return
			}
		}

		node := trie.children[b]

		if depth == 15 {
			append(result, StreamEntry{node.entry.id, node.entry.fields})
		} else {
			end_next := end_key
			if end_key != nil {
				e := end_key.?
				if b == e[depth] {
					end_next = end_key
				} else {
					end_next = nil
				}
			}
			start_next := start_key
			if start_key != nil {
				s := start_key.?
				if b == s[depth] {
					start_next = start_key
				} else {
					start_next = nil
				}
			}
			stream_collect_visit(node.subptr, start_next, end_next, depth + 1, result)
		}
	}
}

entry_id_to_string :: proc(id: StreamEntryID) -> string {
	return fmt.aprintf("%d-%d", id.timestamp, id.seq)
}

entry_id_parse :: proc(fields: int, s: string) -> Maybe(StreamEntryID) {
	parts := strings.split(s, "-")
	defer delete(parts)
	if len(parts) != 2 {
		return nil
	}

	ts, ok1 := strconv.parse_u64(parts[0], 10)
	seq, ok2 := strconv.parse_u64(parts[1], 10)
	if !ok1 || !ok2 {
		if parts[0] == "*" {
			return nil
		} else if parts[1] == "*" {
			seq = 0
			return StreamEntryID{ts, seq}
		}
		return nil
	}
	return StreamEntryID{ts, seq}
}

validate_entryID :: proc(last, new: StreamEntryID) -> bool {
	if last.timestamp < new.timestamp {return true}
	if last.timestamp > new.timestamp {return false}
	if last.seq < new.seq {return true}
	if last.seq > new.seq {return false}
	return false
}

gen_seq :: proc(fields: int) -> u64 {
	return cast(u64)fields + 1
}
