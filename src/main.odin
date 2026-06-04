package odis

main :: proc() {
	when ODIN_OS != .Linux {
		panic("Odis will works only on linux (atleast for now)")
	}

	run(listen())
}
