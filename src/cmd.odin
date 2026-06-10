package odis

import "cmd"
import "core:fmt"
import "core:net"
import "core:strings"
import "core:sys/linux"
import "resp"
import "store"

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
	switch command {
	case "echo":
		return cmd.echo(parsed)

	case "ping":
		return cmd.ping()

	case "set":
		return cmd.set(s, parsed)

	case "get":
		return cmd.get(s, parsed)

	case "rpush":
		return cmd.rpush(s, parsed)

	case "lrange":
		return cmd.lrange(s, parsed)

	case "lpush":
		return cmd.lpush(s, parsed)

	case "llen":
		return cmd.llen(s, parsed)

	case "lpop":
		return cmd.lpop(s, parsed)

	case "blpop":
		return cmd.blpop(s, parsed, client, epfd)

	case "type":
		return cmd.typ(s, parsed)

	case:
		fmt.eprintf("Unknown command: %s\n", command)
		return nil
	}
}
