package cmd

import "../resp"
import "../store"
import "core:net"
import "core:sys/linux"

ping :: #force_inline proc(_: ^store.Storage, _: ^resp.Value, _: net.TCP_Socket, _: linux.Fd) -> Maybe([]u8) {
	pong := "+PONG\r\n"
	return transmute([]u8)pong
}
