package replication

import "core:fmt"
import "core:net"
import "core:strings"

import "../../resp"
import "../../store"
import "core:sys/linux"

psync :: proc(
	s: ^store.Storage,
	parsed: ^resp.Value,
	client: net.TCP_Socket,
	epfd: linux.Fd,
) -> Maybe([]u8) {
	if len(parsed.items) != 3 {
		return resp.Error("WRONG NUMBER OF ARGUMENTS")
	}

	replid: string
	if parsed.items[1].str != "?" {
		// TODO:
		return nil
	}
	switch r in s.role {
	case store.Master:
		replid = r.replid
	case store.Slave:
		return resp.Error("PSYNC SHOULD BE EXECUTED ON MASTER SIDE")
	}
	parts := strings.split(replid, "=")

	ret := fmt.aprintf("FULLRESYNC %s 0", parts[0])
	return resp.Simple(ret)
}
