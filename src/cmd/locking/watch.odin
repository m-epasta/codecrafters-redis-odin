#+feature dynamic-literals
package locking

import "../../resp"
import "../../store"
import "core:net"
import "core:strings"
import "core:sys/linux"

watch :: proc(
	s: ^store.Storage,
	parsed: ^resp.Value,
	client: net.TCP_Socket,
	_: linux.Fd,
) -> Maybe([]u8) {
	if len(parsed.items) < 2 {
		return resp.Error("WRONG NUMBER OF ARGUMENTS")
	}

	client_tx := s.transactions[cast(i64)client]

	if client_tx != nil && client_tx.state == .Active {
		return resp.Error("WATCH inside MULTI is not allowed")
	}

	if client_tx == nil {
		client_tx = new(store.Transaction)
		client_tx.state = .Inactive
		s.transactions[cast(i64)client] = client_tx
	}

	for item in parsed.items[1:] {
		key := strings.clone(item.str)

		if key == "" {
			continue
		}

		ver := store.get_version(&s.trie, key)

		v: u64 = 0
		if ver != nil {
			v = ver.?
		}

		append(&client_tx.lock, (struct {
				key:     string,
				version: u64,
			}){key, v})
	}

	return resp.Ok()
}
