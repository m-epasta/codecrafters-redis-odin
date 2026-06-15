package replication

import "../../resp"
import "../../store"
import "core:fmt"
import "core:net"
import "core:strings"
import "core:sys/linux"

info :: proc(
	_: ^store.Storage,
	parsed: ^resp.Value,
	client: net.TCP_Socket,
	epfd: linux.Fd,
) -> Maybe([]u8) {
	switch len(parsed.items) {
	case 2:
		if strings.to_lower(parsed.items[1].str) == "replication" {
			return ireplication()
		}
	}

	return resp.Ok()
}

ireplication :: proc() -> Maybe([]u8) {
	info := fmt.aprintf("# Replication\r\nrole:master\r\n")
	return resp.Bulk(info)
}
