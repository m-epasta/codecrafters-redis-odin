package odis

import "core:net"

CmdError :: enum {
	ReadError,
	WriteError,
	HandleError,
}

cmd :: proc(socket: ^net.TCP_Socket) -> (ret: int, err: CmdError) {
	buf: [1024]u8
	for {
		bytes_read, recv_err := net.recv(socket^, buf[:])
		if recv_err != nil || bytes_read == 0 {
			break
		}
		resp := "+PONG\r\n"
		net.send(socket^, transmute([]u8)resp)
	}
	return 0, nil
}
