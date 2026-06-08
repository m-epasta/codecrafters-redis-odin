package cmd

import "../resp"
import "../store"

// Always returns, if something goes wrong, nullk bulk string is returned
get :: proc(s: ^store.Storage, parsed: ^resp.Value) -> []u8 {
	if len(parsed.items) != 2 {
		return resp.BulkNull()
	}
	key := parsed.items[1].str
	if key == "" {
		return resp.BulkNull()
	}

	val, ok := store.get(&s.trie, key)
	if !ok {
		return resp.BulkNull()
	}
	switch v in val {
	case string:
		return resp.Bulk(v)
	case [dynamic]string:
		return resp.BulkNull()
	}
	return resp.BulkNull()
}
