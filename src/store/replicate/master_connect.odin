package replicate

import "../../resp"
import "core:bytes"
import "core:fmt"
import "core:net"
import "core:strconv"
import "core:strings"

cn_master :: proc(addr: string, port: int, my_port: int) -> (net.TCP_Socket, string, int) {
	master, err := net.dial_tcp_from_hostname_with_port_override(addr, port)
	if err != nil {
		fmt.panicf("Failed to connect to master at %s:%d: %v", addr, port, err)
	}

	send_cmd(master, []string{"PING"})
	read_resp(master)

	send_cmd(master, []string{"REPLCONF", "listening-port", fmt.tprintf("%d", my_port)})
	read_resp(master)

	send_cmd(master, []string{"REPLCONF", "capa", "psync2"})
	read_resp(master)

	send_cmd(master, []string{"PSYNC", "?", "-1"})

	replid, offset := read_fullresync(master)
	return master, replid, offset
}

send_cmd :: proc(socket: net.TCP_Socket, args: []string) {
	bulks := make([][]u8, len(args))
	defer {
		for b in bulks do delete(b)
	}
	for arg, i in args {
		bulks[i] = resp.Bulk(arg)
	}
	cmd := resp.EncodeArray(bulks)
	defer delete(cmd)
	net.send_tcp(socket, cmd)
}

read_resp :: proc(socket: net.TCP_Socket) {
	buf: [1024]u8
	n, err := net.recv_tcp(socket, buf[:])
	if err != nil {
		fmt.panicf("Failed to read from master: %v", err)
	}
	if _, consumed := resp.parse(buf[:n]); consumed == 0 {
		fmt.panicf("Invalid response from master: %s", string(buf[:n]))
	}
}

read_fullresync :: proc(socket: net.TCP_Socket) -> (replid: string, offset: int) {
	buf: [8192]u8
	total := 0
	marker_str := "+FULLRESYNC "
	marker := transmute([]u8)marker_str

	for {
		n, err := net.recv_tcp(socket, buf[total:])
		if err != nil {
			fmt.panicf("Failed to read FULLRESYNC: %v", err)
		}
		total += n

		idx := bytes.index(buf[:total], marker)
		if idx < 0 {
			if total >= len(buf) do fmt.panicf("FULLRESYNC response too large")
			continue
		}

		crlf := bytes.index(buf[idx:total], []u8{'\r', '\n'})
		if crlf < 0 do continue

		parts := strings.split(string(buf[idx:idx + crlf]), " ")
		if len(parts) < 3 do continue

		replid = strings.clone(parts[1])
		offset, _ = strconv.parse_int(parts[2])

		rdb_start := idx + crlf + 2
		for rdb_start >= total {
			nn, _ := net.recv_tcp(socket, buf[total:])
			total += nn
		}
		resp.parse(buf[rdb_start:total])

		return
	}
}
