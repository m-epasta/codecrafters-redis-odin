package odis

import "core:net"

CmdError :: enum {
	ReadError,
	WriteError,
	HandleError,
}

cmd :: proc(socket: ^net.TCP_Socket) -> (ret: int, err: CmdError) {
	resp := "+PONG\r\n"
	net.send(socket^, transmute([]u8)resp)
	return 0, nil
}
