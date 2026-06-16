package odis

import "core:crypto/sha2"
import "core:encoding/hex"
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
			return store.Slave{master_host = strings.clone(parts[0]), master_port = master_port},
				true
		}
		return store.Master{}, false
	}
	return store.Master{}, false
}

gen_replid :: proc() -> string {
	randomized := rand.create(cast(u64)time.to_unix_seconds(time.now()))
	ctx := sha2.Context_256{}
	sha2.init_256(&ctx)
	sha2.update(&ctx, randomized._buf[:])
	buf: [32]u8
	sha2.final(&ctx, buf[:])
	en, _ := hex.encode(buf[:20])
	return string(en)
}
