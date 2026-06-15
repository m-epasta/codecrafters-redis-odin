package list

import "../../resp"
import "../../store"
import "core:net"
import "core:strconv"
import "core:strings"
import "core:sys/linux"
import "core:time"

blpop :: proc(
	s: ^store.Storage,
	parsed: ^resp.Value,
	client: net.TCP_Socket,
	epfd: linux.Fd,
) -> Maybe([]u8) {
	if len(parsed.items) < 3 {
		return resp.Error("WRONG NUMBER OF ARGUMENTS")
	}

	timeout_idx := len(parsed.items) - 1
	timeout_str := parsed.items[timeout_idx].str
	ftimeout, ok := strconv.parse_f64(timeout_str)
	if !ok {
		return resp.Error("INVALID TIMEOUT")
	}

	for i := 1; i < timeout_idx; i += 1 {
		key := parsed.items[i].str
		val := store.get(&s.trie, key)
		if val == nil {
			continue
		}
		#partial switch &v in val.? {
		case [dynamic]string:
			if len(v) > 0 {
				elem := pop_front(&v)
				store.insert(s, key, v, 0)
				elements: [dynamic]string
				append(&elements, key)
				append(&elements, elem)
				return resp.ConcreteArray(elements)
			}
		}
	}

	now_ms := time.time_to_unix_nano(time.now()) / 1_000_000
	deadline: i64 = 0
	if ftimeout > 0 {
		deadline = now_ms + i64(ftimeout * 1000)
	}

	keys := make([dynamic]string)
	for i := 1; i < timeout_idx; i += 1 {
		append(&keys, strings.clone(parsed.items[i].str))
	}

	store.block_client(s, cast(i64)client, cast(i64)epfd, keys, nil, deadline)
	linux.epoll_ctl(epfd, .DEL, linux.Fd(client), nil)

	return nil
}
