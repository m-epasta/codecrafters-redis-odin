package odis

import "cmd"
import "core:fmt"
import "core:net"
import "core:strings"
import "core:sys/linux"
import "resp"
import "store"

Command :: struct {
	name: string,
	run:  proc(s: ^store.Storage, parsed: ^resp.Value, client: net.TCP_Socket, epfd: linux.Fd) -> Maybe([]u8),
}

commands := [?]Command{
	{"echo",   proc(_: ^store.Storage, parsed: ^resp.Value, _: net.TCP_Socket, _: linux.Fd) -> Maybe([]u8) { return cmd.echo(parsed) }},
	{"ping",   proc(_: ^store.Storage, _: ^resp.Value, _: net.TCP_Socket, _: linux.Fd) -> Maybe([]u8) { return cmd.ping() }},
	{"set",    proc(s: ^store.Storage, parsed: ^resp.Value, _: net.TCP_Socket, _: linux.Fd) -> Maybe([]u8) { return cmd.set(s, parsed) }},
	{"get",    proc(s: ^store.Storage, parsed: ^resp.Value, _: net.TCP_Socket, _: linux.Fd) -> Maybe([]u8) { return cmd.get(s, parsed) }},
	{"rpush",  proc(s: ^store.Storage, parsed: ^resp.Value, _: net.TCP_Socket, _: linux.Fd) -> Maybe([]u8) { return cmd.rpush(s, parsed) }},
	{"lrange", proc(s: ^store.Storage, parsed: ^resp.Value, _: net.TCP_Socket, _: linux.Fd) -> Maybe([]u8) { return cmd.lrange(s, parsed) }},
	{"lpush",  proc(s: ^store.Storage, parsed: ^resp.Value, _: net.TCP_Socket, _: linux.Fd) -> Maybe([]u8) { return cmd.lpush(s, parsed) }},
	{"llen",   proc(s: ^store.Storage, parsed: ^resp.Value, _: net.TCP_Socket, _: linux.Fd) -> Maybe([]u8) { return cmd.llen(s, parsed) }},
	{"lpop",   proc(s: ^store.Storage, parsed: ^resp.Value, _: net.TCP_Socket, _: linux.Fd) -> Maybe([]u8) { return cmd.lpop(s, parsed) }},
	{"blpop",  cmd.blpop},
	{"type",   proc(s: ^store.Storage, parsed: ^resp.Value, _: net.TCP_Socket, _: linux.Fd) -> Maybe([]u8) { return cmd.typ(s, parsed) }},
}

handle_command :: proc(client: net.TCP_Socket, data: []u8, s: ^store.Storage, epfd: linux.Fd) {
	parsed, _ := resp.parse(data)
	if response, ok := match_cmd(s, &parsed, client, epfd).?; ok {
		net.send_tcp(client, transmute([]u8)response)
		return
	}
	if !store.is_blocked(s, cast(i64)client) {
		response := "-ERR INTERNAL\r\n"
		net.send_tcp(client, transmute([]u8)response)
	}
}

match_cmd :: proc(
	s: ^store.Storage,
	parsed: ^resp.Value,
	client: net.TCP_Socket,
	epfd: linux.Fd,
) -> Maybe([]u8) {
	command := strings.to_lower(parsed.items[0].str)

	for c in commands {
		if c.name == command {
			return c.run(s, parsed, client, epfd)
		}
	}

	fmt.eprintf("Unknown command: %s\n", command)
	return nil
}
