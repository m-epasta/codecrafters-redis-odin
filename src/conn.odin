package odis

import "core:fmt"
import "core:net"
import "core:sys/linux"

listen :: proc(port: int) -> net.TCP_Socket {
	socket, err := net.listen_tcp(net.Endpoint{port = port, address = net.IP4_Loopback})
	if err != nil {
		fmt.panicf("%s", err)
	}
	return socket
}

set_nonblocking :: proc(socket: net.TCP_Socket) {
	fd := linux.Fd(socket)
	flags, _ := linux.fcntl(fd, linux.F_GETFL)
	linux.fcntl(fd, linux.F_SETFL, flags | {.NONBLOCK})
}
