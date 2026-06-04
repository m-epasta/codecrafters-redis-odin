package odis

import "core:bytes"
import "core:fmt"
import "core:net"
import "core:strings"

import "./"

main :: proc() {
	listen_socket, listen_err := net.listen_tcp(
		net.Endpoint{port = 6379, address = net.IP4_Loopback},
	)
	if listen_err != nil {
		fmt.panicf("%s", listen_err)
	}
	client_socket, _, accept_err := net.accept_tcp(listen_socket)
	if accept_err != nil {
		fmt.panicf("%s", accept_err)
	}

	ret, err := cmd(&client_socket)
}
