package odis

import "core:crypto/sha3"
import "core:encoding/base32"
import "core:math/rand"
import "core:strings"
import "core:time"
import "store"

CmdTyp :: enum {
	Role,
}

parse_argument :: proc(typ: CmdTyp, raw: string) -> (store.Role, bool) {
	switch typ {
	case .Role:
		parts := strings.split(raw, " ")
		if len(parts) == 2 && len(parts[0]) > 0 && len(parts[1]) > 0 {
			return store.Slave{}, true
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
