package cmd

import "../resp"
import "../store"
import "core:strings"

lpop :: proc(s: ^store.Storage, parsed: ^resp.Value) -> Maybe([]u8) {
	if len(parsed.items) < 2 {
		return resp.Error("WRONG NUMBER OF ARGUMENTS")
	}

	key := strings.clone(parsed.items[1].str)
	if key == "" {
		return nil
	}

	val := store.get(&s.trie, key)
	if val == nil {
		return resp.BulkNull()
	}

	#partial switch &v in val.? {
	case [dynamic]string:
		if len(v) == 0 {
			return resp.BulkNull()
		}
		elem := pop_front(&v)
		store.insert(s, key, v, 0)
		return resp.Bulk(elem)
	case:
		return resp.BulkNull()
	}

	unreachable()
}
