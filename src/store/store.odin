package store

// Radix KV storage
Storage :: struct {
	trie: RadixTrie,
}

RadixTrie :: struct {
	children: map[byte]^Item,
}

Item :: struct {
	key:    string,
	val:    string,
	prefix: string,
	subptr: ^RadixTrie,
}

init_store :: proc() -> ^Storage {
	store := new(Storage)
	trie := new(RadixTrie)
	trie.children = make(map[byte]^Item)
	store.trie = trie^
	return store
}

insert :: proc(s: ^Storage, key: string, val: string) -> bool {
	if len(key) == 0 {
		return false
	}

	curr := &s.trie
	pos := 0

	for pos < len(key) {
		item, ok := curr.children[key[pos]]
		if !ok {
			new_item := new(Item)
			new_item.key = key
			new_item.prefix = key[pos:]
			new_item.val = val
			new_item.subptr = new(RadixTrie)
			new_item.subptr.children = make(map[byte]^Item)
			curr.children[key[pos]] = new_item
			return true
		}

		prefix := item.prefix
		common := 0
		max_common := len(prefix)
		if len(key) - pos < max_common {
			max_common = len(key) - pos
		}
		for common < max_common && prefix[common] == key[pos + common] {
			common += 1
		}

		if common == len(prefix) {
			if pos + common == len(key) {
				item.key = key
				item.val = val
				return true
			}
			pos += len(prefix)
			curr = item.subptr
		} else {
			old_suffix := prefix[common:]

			mid := new(RadixTrie)
			mid.children = make(map[byte]^Item)

			exist_item := new(Item)
			exist_item.prefix = old_suffix
			exist_item.key = item.key
			exist_item.val = item.val
			exist_item.subptr = item.subptr
			mid.children[old_suffix[0]] = exist_item

			item.prefix = prefix[:common]
			item.subptr = mid
			item.key = ""
			item.val = ""

			new_suffix := key[pos + common:]
			if len(new_suffix) > 0 {
				new_item := new(Item)
				new_item.key = key
				new_item.prefix = new_suffix
				new_item.val = val
				new_item.subptr = new(RadixTrie)
				new_item.subptr.children = make(map[byte]^Item)
				mid.children[new_suffix[0]] = new_item
			} else {
				item.key = key
				item.val = val
			}
			return true
		}
	}

	return false
}

get :: proc(root: ^RadixTrie, key: string) -> string {
	curr := root
	pos := 0
	for pos < len(key) {
		item, ok := curr.children[key[pos]]
		if !ok {
			return ""
		}
		prefix := item.prefix
		if pos + len(prefix) <= len(key) && key[pos:pos + len(prefix)] == prefix {
			if pos + len(prefix) == len(key) {
				return item.val
			}
			curr = item.subptr
			pos += len(prefix)
		} else {
			return ""
		}
	}
	return ""
}
