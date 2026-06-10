package cmd

import "../resp"
import "../store"
import "core:net"
import "core:sys/linux"

echo :: proc(_: ^store.Storage, parsed: ^resp.Value, _: net.TCP_Socket, _: linux.Fd) -> Maybe([]u8) {
	return resp.Bulk(parsed.items[1].str)
}
