package cmd

import "../resp"
import "../store"
import "core:strings"

lpush :: proc(s: ^store.Storage, parsed: ^resp.Value) -> Maybe([]u8) {
	if len(parsed.items) < 3 {
		return nil
	}

	key := strings.clone(parsed.items[1].str)
	if key == "" {
		return nil
	}

	existing := store.get(&s.trie, key)
	list: [dynamic]string
	if existing != nil {
		switch v in existing.? {
		// TODO:
		case string:
			list = make([dynamic]string)
		case [dynamic]string:
			list = v
		}
	} else {
		list = make([dynamic]string)
	}

	for i := 2; i < len(parsed.items); i += 1 {
		inject_at(&list, 0, strings.clone(parsed.items[i].str))
	}

	store.insert(s, key, list, 0)

	return resp.Integer(len(list))
}
