package transaction

import "../../dispatch"
import "../../resp"
import "../../store"
import "core:net"
import "core:sys/linux"

exec :: proc(
	s: ^store.Storage,
	_: ^resp.Value,
	client: net.TCP_Socket,
	epfd: linux.Fd,
) -> Maybe([]u8) {
	client_tx := s.transactions[cast(i64)client]
	if client_tx == nil || client_tx.state != .Active {
		return resp.Error("EXEC without MULTI")
	}

	client_tx.state = .Running

	for lock in client_tx.lock {
		ver := store.get_version(&s.trie, lock.key)
		current_ver: u64 = 0
		if ver != nil {
			current_ver = ver.?
		}
		if current_ver != lock.version {
			for &v in client_tx.queued {
				resp.free_value(&v)
			}
			clear(&client_tx.queued)
			clear(&client_tx.lock)
			client_tx.state = .Inactive
			return resp.NullArray()
		}
	}

	n := len(client_tx.queued)
	if n == 0 {
		return resp.ArrayEmpty()
	}
	items := make([][]u8, n)
	defer delete(items)

	for i := 0; i < n; i += 1 {
		cmd := &client_tx.queued[i]
		if resp_val, ok := dispatch.match_cmd(s, cmd, client, epfd).?; ok {
			items[i] = resp_val
		} else {
			items[i] = resp.BulkNull()
		}
	}

	result := resp.EncodeArray(items)

	for &v in client_tx.queued {
		resp.free_value(&v)
	}
	clear(&client_tx.queued)
	clear(&client_tx.lock)
	client_tx.state = .Inactive

	return result
}
