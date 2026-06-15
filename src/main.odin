package odis

import "core:os"
import "core:strconv"
import "dispatch"
import "store"

main :: proc() {
	when ODIN_OS != .Linux {
		panic("Odis will works only on linux (atleast for now)")
	}

	args := os.args
	port := 6379
	if len(args) == 3 && args[1] == "--port" {
		p, ok := strconv.parse_int(args[2], 10)
		if ok {
			port = p
		}
	}

	dispatch.match_cmd = match_cmd
	store_ := store.init_store()
	run(listen(port), store_)
}
