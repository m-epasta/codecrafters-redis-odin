package odis

import cli "../libs/odin-cli"
import "core:fmt"
import "core:os"
import "dispatch"
import "store"

main :: proc() {
	when ODIN_OS != .Linux {
		panic("Odis will works only on linux (atleast for now)")
	}

	dispatch.match_cmd = match_cmd
	store_ := store.init_store()

	arguments := os.args
	if len(arguments) == 1 {
		run(listen(6379), store_, store.Master{})
		return
	}

	config, _, err := cli.parse_arguments_as_type(arguments[1:], Config)
	if err != nil {
		fmt.eprintf("Could not parse arguments: %s\n", err)
		os.exit(1)
	}

	if config.replicaof != "" {
		parsed, ok := parse_argument(.Role, config.replicaof)
		run(listen(config.port), store_, parsed)
	} else {
		run(listen(config.port), store_, store.Master{})
	}
}
