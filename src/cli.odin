package odis

Config :: struct {
	port:      int `cli:p,port`,
	replicaof: string `cli:replicaof`,
}
