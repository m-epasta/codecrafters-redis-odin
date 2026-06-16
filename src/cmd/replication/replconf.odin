package replication

import "core:net"

import "../../resp"
import "../../store"
import "core:sys/linux"

replconf :: proc(
	_: ^store.Storage,
	_: ^resp.Value,
	_: net.TCP_Socket,
	_: linux.Fd,
) -> Maybe([]u8) {
	return resp.Ok()
}
