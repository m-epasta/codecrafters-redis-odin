package odis

import "core:net"

handle_command :: proc(client: net.TCP_Socket, data: []u8) {
	resp := "+PONG\r\n"
	net.send_tcp(client, transmute([]u8)resp)
}
