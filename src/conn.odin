package odis

import "core:fmt"
import "core:net"

conn :: proc(socket: ^net.TCP_Socket) -> (ret: int, err: CmdError) {
	return cmd(socket)
}

listen :: proc() -> net.TCP_Socket {
	listen_socket, listen_err := net.listen_tcp(
		net.Endpoint{port = 6379, address = net.IP4_Loopback},
	)
	if listen_err != nil {
		fmt.panicf("%s", listen_err)
	}
	return listen_socket
}

accept :: proc(listener: net.TCP_Socket) -> net.TCP_Socket {
	client_socket, _, accept_err := net.accept_tcp(listener)
	if accept_err != nil {
		fmt.panicf("%s", accept_err)
	}
	return client_socket
}
