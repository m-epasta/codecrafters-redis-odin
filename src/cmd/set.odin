package cmd

import "../resp"
import "../store"
import "core:net"
import "core:strconv"
import "core:strings"
import "core:sys/linux"
import "core:time"

set :: proc(s: ^store.Storage, parsed: ^resp.Value, _: net.TCP_Socket, _: linux.Fd) -> Maybe([]u8) {
	// SET *key* *val* *ex/px* *int*
	length := len(parsed.items)
	if length < 3 {
		return nil
	}

	key := strings.clone(parsed.items[1].str)
	val := strings.clone(parsed.items[2].str)
	if key == "" || val == "" {
		return nil
	}

	expiry_val: i64 = 0
	if length == 5 {
		ttl, ok := strconv.parse_i64(parsed.items[4].str)
		if ok && ttl > 0 {
			now := time.time_to_unix_nano(time.now()) / 1_000_000
			switch strings.to_lower(parsed.items[3].str) {
			case "ex":
				expiry_val = now + (ttl * 1000)
			case "px":
				expiry_val = now + ttl
			}
		}
	}

	ok := store.insert(s, key, val, expiry_val)

	if ok {
		return resp.Ok()
	}

	return nil
}
