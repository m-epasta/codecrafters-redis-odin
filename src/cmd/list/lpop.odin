package list

import "../../resp"
import "../../store"
import "core:net"
import "core:strconv"
import "core:strings"
import "core:sys/linux"

lpop :: proc(
	s: ^store.Storage,
	parsed: ^resp.Value,
	_: net.TCP_Socket,
	_: linux.Fd,
) -> Maybe([]u8) {
	length := len(parsed.items)
	if length < 2 {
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

	if length == 2 {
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
	}

	#partial switch &v in val.? {
	case [dynamic]string:
		if len(v) == 0 {
			return resp.BulkNull()
		}
		pop_val := parsed.items[2].str
		ipop, ok := strconv.parse_int(pop_val, 10)
		if !ok {
			return resp.Error("GIVEN INDEX IS INVALID")
		}
		elements: [dynamic]string
		for i := 0; i < ipop; i += 1 {
			append(&elements, pop_front(&v))
		}
		store.insert(s, key, v, 0)
		return resp.ConcreteArray(elements)
	case:
		return resp.BulkNull()
	}

	unreachable()
}
