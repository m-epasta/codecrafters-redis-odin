package store

import "../resp/"
import "core:fmt"
import "core:strconv"

Op :: enum {
	Add,
}

apply :: proc(s: ^Storage, key: string, op: Op, $T: typeid) -> Maybe([]u8) {
	ptr, ok := get(&s.trie, key).?
	if !ok {return nil}

	#partial switch v in ptr {
	case string:
		when T == i64 {
			return apply_i64(s, key, ptr, v, op)
		}
	}

	return nil
}

@(private)
apply_i64 :: proc(s: ^Storage, key: string, ptr: ^StoreValue, v: string, op: Op) -> Maybe([]u8) {
	#partial switch op {
	case .Add:
		parsed, ok := strconv.parse_i64(v)
		if !ok {return resp.Error("value is not an integer or out of range")}
		ptr^ = fmt.tprintf("%d", parsed + 1)
		return resp.Integer(cast(int)parsed + 1)
	}

	return nil
}
