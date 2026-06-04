package odis

import "./"

main :: proc() {
	listener := listen()
	for {
		client := accept(listener)
		conn(&client)
	}
}
