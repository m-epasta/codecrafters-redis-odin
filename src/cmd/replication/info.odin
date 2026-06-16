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
	info := "# Replication\r\n"
	#partial switch r in s.role {
	case store.Master:
		role_str = "master"
		info = fmt.aprintf(
			"%srole:%s\r\nmaster_replid:%s\r\nmaster_repl_offset:%d\r\n",
			info,
			role_str,
			r.replid,
			r.repl_offset,
		)
	case store.Slave:
		role_str = "slave"
		info = fmt.aprintf("%srole:%s\r\n", info, role_str)
	}
	return resp.Bulk(info)
}
