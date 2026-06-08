package cmd

import "../resp"
import "../store"
import "core:strings"

set :: proc(s: ^store.Storage, parsed: ^resp.Value) -> Maybe([]u8) {
	// SET *key* *val* *ex/px* *int*
	if len(parsed.items) != 3 {
		// TODO: Expiry
		return nil
	}

	key := strings.clone(parsed.items[1].str)
	val := strings.clone(parsed.items[2].str)
	if key == "" || val == "" {
		return nil
	}

	ok := store.insert(s, key, val)

	if ok {
		return resp.Ok()
	}

	return nil
}
