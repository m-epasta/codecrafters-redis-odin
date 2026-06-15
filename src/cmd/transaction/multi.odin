package transaction

import "../../resp"
import "../../store"
import "core:net"
import "core:sys/linux"

multi :: proc(
	s: ^store.Storage,
	_: ^resp.Value,
	client: net.TCP_Socket,
	_: linux.Fd,
) -> Maybe([]u8) {
	store.init_ts(s, client)
	return resp.Ok()
}
