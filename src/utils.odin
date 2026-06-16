package odis

import "core:strings"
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
