package odis

import "store"

main :: proc() {
	when ODIN_OS != .Linux {
		panic("Odis will works only on linux (atleast for now)")
	}

	store_ := store.init_store()
	run(listen(), store_)
}
