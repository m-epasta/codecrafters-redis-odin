package odis

import "cmd"
import "core:fmt"
import "core:net"
import "core:strings"
import "resp"
import "store"

handle_command :: proc(client: net.TCP_Socket, data: []u8, store: ^store.Storage) {
	parsed, _ := resp.parse(data)
	if response, ok := match_cmd(store, &parsed).?; ok {
		net.send_tcp(client, transmute([]u8)response)
		return
	}
	response := "-ERR INTERNAL\r\n"
	net.send_tcp(client, transmute([]u8)response)
}

match_cmd :: proc(store: ^store.Storage, parsed: ^resp.Value) -> Maybe([]u8) {
	command := parsed.items[0].str
	switch strings.to_lower(command) {
	case "echo":
		return cmd.echo(parsed)

	case "ping":
		return cmd.ping()

	case "set":
		return cmd.set(store, parsed)

	case "get":
		return cmd.get(store, parsed)

	case "rpush":
		return cmd.rpush(store, parsed)

	case "lrange":
		return cmd.lrange(store, parsed)

	case "lpush":
		return cmd.lpush(store, parsed)

	case "llen":
		return cmd.llen(store, parsed)

	case "lpop":
		return cmd.lpop(store, parsed)

	case:
		fmt.eprintf("Unkown command: %s\n", command)
		return nil
	}
}
