#+feature dynamic-literals

package odis

import "cmd"
import "core:fmt"
import "core:net"
import "core:strings"
import "core:sys/linux"
import "resp"
import "store"

RunProc :: proc(
	s: ^store.Storage,
	parsed: ^resp.Value,
	client: net.TCP_Socket,
	epfd: linux.Fd,
) -> Maybe([]u8)

commands := map[string]RunProc {
	"echo"   = cmd.echo,
	"ping"   = cmd.ping,
	"set"    = cmd.set,
	"get"    = cmd.get,
	"rpush"  = cmd.rpush,
	"lrange" = cmd.lrange,
	"lpush"  = cmd.lpush,
	"llen"   = cmd.llen,
	"lpop"   = cmd.lpop,
	"blpop"  = cmd.blpop,
	"type"   = cmd.typ,
	"xadd"   = cmd.xadd,
	"xrange" = cmd.xrange,
	"xread"  = cmd.xread,
}

handle_command :: proc(client: net.TCP_Socket, data: []u8, s: ^store.Storage, epfd: linux.Fd) {
	parsed, _ := resp.parse(data)
	if response, ok := match_cmd(s, &parsed, client, epfd).?; ok {
		net.send_tcp(client, transmute([]u8)response)
		return
	}
	if !store.is_blocked(s, cast(i64)client) {
		response := "-ERR INTERNAL\r\n"
		net.send_tcp(client, transmute([]u8)response)
	}
}

match_cmd :: proc(
	s: ^store.Storage,
	parsed: ^resp.Value,
	client: net.TCP_Socket,
	epfd: linux.Fd,
) -> Maybe([]u8) {
	command := strings.to_lower(parsed.items[0].str)

	if run, ok := commands[command]; ok {
		return run(s, parsed, client, epfd)
	}

	fmt.eprintf("Unknown command: %s\n", command)
	return nil
}
