package transaction

import "../../resp"
import "../../store"
import "core:net"
import "core:sys/linux"

discard :: proc(
	s: ^store.Storage,
	_: ^resp.Value,
	client: net.TCP_Socket,
	_: linux.Fd,
) -> Maybe([]u8) {
	client_tx := s.transactions[cast(i64)client]
	if client_tx == nil || client_tx.state == .Inactive {
		return resp.Error("DISCARD without MULTI")
	}

	clear(&client_tx.queued)
	clear(&client_tx.lock)

	client_tx.state = .Inactive

	return resp.Ok()
}
