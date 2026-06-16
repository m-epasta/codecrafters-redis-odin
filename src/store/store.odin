package store

import "../resp"
import "core:net"
import "core:time"

StoreValue :: union {
	string, // single value
	[dynamic]string, // List
	Stream,
}

BlockedClient :: struct {
	fd:       i64,
	epfd:     i64,
	keys:     [dynamic]string,
	ids:      [dynamic]string,
	deadline: i64,
}

Transaction :: struct {
	state:  enum {
		Active,
		Running,
		Inactive,
	},
	queued: [dynamic]resp.Value,
	lock:   [dynamic]struct {
		key:     string,
		version: u64,
	},
}

Master :: struct {
	replid:      string,
	repl_offset: u32,
}
Slave :: struct {
	conn:        net.TCP_Socket,
	master_host: string,
	master_port: int,
	replid:      string,
	repl_offset: int,
}

Role :: union {
	Master,
	Slave,
}

// Radix KV storage
Storage :: struct {
	trie:            RadixTrie,
	blocked_clients: [dynamic]BlockedClient,
	transactions:    map[i64]^Transaction,
	role:            Role,
}

RadixTrie :: struct {
	children: map[byte]^Item,
}

Item :: struct {
	key:     string,
	val:     StoreValue,
	prefix:  string,
	expiry:  i64,
	version: u64,
	subptr:  ^RadixTrie,
}

init_store :: proc() -> ^Storage {
	store := new(Storage)
	trie := new(RadixTrie)
	trie.children = make(map[byte]^Item)
	store.trie = trie^
	store.blocked_clients = make([dynamic]BlockedClient)
	store.transactions = make(map[i64]^Transaction)
	return store
}

block_client :: proc(
	s: ^Storage,
	fd: i64,
	epfd: i64,
	keys: [dynamic]string,
	ids: [dynamic]string,
	deadline: i64,
) {
	append(&s.blocked_clients, BlockedClient{fd, epfd, keys, ids, deadline})
}

unblock_client :: proc(s: ^Storage, idx: int) {
	unordered_remove(&s.blocked_clients, idx)
}

is_blocked :: proc(s: ^Storage, fd: i64) -> bool {
	for bc in s.blocked_clients {
		if bc.fd == fd {
			return true
		}
	}
	return false
}

init_ts :: #force_inline proc(s: ^Storage, client: net.TCP_Socket) {
	ts := s.transactions[cast(i64)client]
	if ts == nil {
		ts = new(Transaction)
		s.transactions[cast(i64)client] = ts
	}
	ts.state = .Active
	ts.queued = make([dynamic]resp.Value)
}

insert :: proc(s: ^Storage, key: string, val: StoreValue, expiry: i64) -> bool {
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
			new_item.expiry = expiry
			new_item.version = 1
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
				item.expiry = expiry
				item.version += 1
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
			exist_item.expiry = item.expiry
			exist_item.version = item.version
			exist_item.subptr = item.subptr
			mid.children[old_suffix[0]] = exist_item

			item.prefix = prefix[:common]
			item.subptr = mid
			item.key = ""
			item.val = ""
			item.expiry = 0
			item.version = 0

			new_suffix := key[pos + common:]
			if len(new_suffix) > 0 {
				new_item := new(Item)
				new_item.key = key
				new_item.prefix = new_suffix
				new_item.val = val
				new_item.expiry = expiry
				new_item.version = 1
				new_item.subptr = new(RadixTrie)
				new_item.subptr.children = make(map[byte]^Item)
				mid.children[new_suffix[0]] = new_item
			} else {
				item.key = key
				item.val = val
				item.expiry = expiry
				item.version = 1
			}
			return true
		}
	}

	return false
}

get :: proc(root: ^RadixTrie, key: string) -> Maybe(^StoreValue) {
	curr := root
	pos := 0
	for pos < len(key) {
		item, ok := curr.children[key[pos]]
		if !ok {
			return nil
		}
		prefix := item.prefix
		if pos + len(prefix) <= len(key) && key[pos:pos + len(prefix)] == prefix {
			if pos + len(prefix) == len(key) {
				if item.key != "" && item.expiry != 0 {
					if time.time_to_unix_nano(time.now()) / 1_000_000 >= item.expiry {
						if len(item.subptr.children) == 0 {
							delete_key(&curr.children, key[pos])
						} else {
							if l, ok := item.val.([dynamic]string); ok {
								delete(l)
							}
							item.key = ""
							item.val = ""
							item.expiry = 0
						}
						return nil
					}
				}
				return &item.val
			}
			curr = item.subptr
			pos += len(prefix)
		} else {
			return nil
		}
	}
	return nil
}

get_version :: proc(root: ^RadixTrie, key: string) -> Maybe(u64) {
	curr := root
	pos := 0
	for pos < len(key) {
		item, ok := curr.children[key[pos]]
		if !ok {
			return nil
		}
		prefix := item.prefix
		if pos + len(prefix) <= len(key) && key[pos:pos + len(prefix)] == prefix {
			if pos + len(prefix) == len(key) {
				if item.key != "" && item.expiry != 0 {
					if time.time_to_unix_nano(time.now()) / 1_000_000 >= item.expiry {
						return nil
					}
				}
				if item.key == "" {
					return nil
				}
				return item.version
			}
			curr = item.subptr
			pos += len(prefix)
		} else {
			return nil
		}
	}
	return nil
}

delete_expired :: proc(s: ^Storage) {
	now := time.time_to_unix_nano(time.now()) / 1_000_000
	delete_expired_node(&s.trie, now)
}

delete_expired_node :: proc(trie: ^RadixTrie, now: i64) {
	to_delete: [dynamic]byte
	defer delete(to_delete)

	for byte_key, item in trie.children {
		if item.subptr != nil {
			delete_expired_node(item.subptr, now)
		}
		if item.key != "" && item.expiry != 0 && now >= item.expiry {
			if len(item.subptr.children) == 0 {
				append(&to_delete, byte_key)
			} else {
				if l, ok := item.val.([dynamic]string); ok {
					delete(l)
				}
				item.key = ""
				item.val = ""
				item.expiry = 0
			}
		}
	}

	for key in to_delete {
		delete_key(&trie.children, key)
	}
}
