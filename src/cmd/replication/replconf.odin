package replication

import "core:net"

import "../../resp"
import "../../store"
import "core:sys/linux"

replconf :: proc(
	s: ^store.Storage,
	parsed: ^resp.Value,
	client: net.TCP_Socket,
	epfd: linux.Fd,
) -> Maybe([]u8) {
	return resp.Ok()
}
