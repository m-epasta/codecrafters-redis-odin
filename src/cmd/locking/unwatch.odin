package locking

import "../../resp"
import "../../store"
import "core:net"
import "core:sys/linux"

unwatch :: proc(
	s: ^store.Storage,
	_: ^resp.Value,
	client: net.TCP_Socket,
	_: linux.Fd,
) -> Maybe([]u8) {
	client_tx := s.transactions[cast(i64)client]

	if client_tx != nil {
		clear(&client_tx.lock)
	}

	return resp.Ok()
}
