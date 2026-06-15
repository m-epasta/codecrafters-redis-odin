package odis

import "dispatch"
import "store"

main :: proc() {
	when ODIN_OS != .Linux {
		panic("Odis will works only on linux (atleast for now)")
	}

	dispatch.match_cmd = match_cmd
	store_ := store.init_store()
	run(listen(), store_)
}
