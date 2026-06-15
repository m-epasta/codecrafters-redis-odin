#+feature dynamic-literals

package odis

import "cmd"
import "cmd/list"
import "cmd/stream"
import "cmd/transaction"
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
	"rpush"  = list.rpush,
	"lrange" = list.lrange,
	"lpush"  = list.lpush,
	"llen"   = list.llen,
	"lpop"   = list.lpop,
	"blpop"  = list.blpop,
	"type"   = cmd.typ,
	"xadd"   = stream.xadd,
	"xrange" = stream.xrange,
	"xread"  = stream.xread,
	"incr"   = transaction.incr,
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
