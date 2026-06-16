package odis

import "core:crypto/sha3"
import "core:encoding/base32"
import "core:math/rand"
import "core:strconv"
import "core:strings"
import "core:time"
import "store"

CmdTyp :: enum {
	Role,
}

parse_argument :: proc(typ: CmdTyp, raw: string, my_port: int) -> (store.Role, bool) {
	switch typ {
	case .Role:
		parts := strings.split(raw, " ")
		if len(parts) == 2 && len(parts[0]) > 0 && len(parts[1]) > 0 {
			master_port, ok := strconv.parse_int(parts[1])
			if !ok do return store.Master{}, false
			return store.Slave{
				master_host = strings.clone(parts[0]),
				master_port = master_port,
			}, true
		}
		return store.Master{}, false
	}
	return store.Master{}, false
}

gen_replid :: proc() -> string {
	randomized := rand.create(cast(u64)time.to_unix_seconds(time.now()))
	ctx := sha3.Context{}
	sha3.init_256(&ctx)
	sha3.update(&ctx, randomized._buf[:])
	buf: [32]u8
	sha3.final(&ctx, buf[:])
	en := base32.encode(buf[:])
	return transmute(string)en[:]
}
