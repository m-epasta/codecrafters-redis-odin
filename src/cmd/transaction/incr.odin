package transaction

import "../../resp/"
import "../../store/"
import "core:net"
import "core:strings"
import "core:sys/linux"

incr :: proc(
	s: ^store.Storage,
	parsed: ^resp.Value,
	_: net.TCP_Socket,
	_: linux.Fd,
) -> Maybe([]u8) {
	if len(parsed.items) != 2 {
		return resp.Error("WRONG NUMBER OF ARGUMENTS")
	}

	key := strings.clone(parsed.items[1].str)
	if key == "" {
		return nil
	}

	return store.apply(s, key, .Add, .I64)
}
