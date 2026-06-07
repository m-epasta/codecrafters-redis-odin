package odis

import "cmd"
import "core:fmt"
import "core:net"
import "core:strings"
import "resp"

handle_command :: proc(client: net.TCP_Socket, data: []u8) {
	parsed, _ := resp.parse(data)
	if response, ok := match_cmd(&parsed); ok {
		net.send_tcp(client, transmute([]u8)response)
		return
	}
	response := "+PONG\r\n"
	net.send_tcp(client, transmute([]u8)response)
}

match_cmd :: proc(parsed: ^resp.Value) -> ([]u8, bool) {
	command := parsed.items[0].str
	switch strings.to_lower(command) {
	case "echo":
		return cmd.echo(parsed), true

	case "ping":
		return cmd.ping(), true

	case:
		fmt.eprintf("Unkown command: %s\n", command)
		return {}, false
	}
}
