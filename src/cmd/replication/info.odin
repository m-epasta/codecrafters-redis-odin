package replication

import "../../resp"
import "../../store"
import "core:fmt"
import "core:net"
import "core:strings"
import "core:sys/linux"

info :: proc(
	s: ^store.Storage,
	parsed: ^resp.Value,
	client: net.TCP_Socket,
	epfd: linux.Fd,
) -> Maybe([]u8) {
	switch len(parsed.items) {
	case 2:
		if strings.to_lower(parsed.items[1].str) == "replication" {
			return ireplication(s)
		}
	}

	return resp.Ok()
}

ireplication :: proc(s: ^store.Storage) -> Maybe([]u8) {
	role_str := "slave"
	#partial switch r in s.role {
	case store.Master:
		role_str = "master"
	case store.Slave:
		role_str = "slave"
	}
	info := fmt.aprintf("# Replication\r\nrole:%s\r\n", role_str)
	return resp.Bulk(info)
}
