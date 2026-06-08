package cmd

import "../resp"
import "../store"

// Always returns, if something goes wrong, nullk bulk string is returned
get :: proc(s: ^store.Storage, parsed: ^resp.Value) -> []u8 {
	// GET *key*
	if len(parsed.items) != 2 {
		return resp.BulkNull()
	}
	key := parsed.items[1].str
	if key == "" {
		return resp.BulkNull()
	}

	val := store.get(&s.trie, key)
	if val == "" {
		return resp.BulkNull()
	}
	return resp.Bulk(val)
}
