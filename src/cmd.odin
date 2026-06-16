#+feature dynamic-literals

package odis

import "cmd"
import "cmd/list"
import "cmd/locking"
import "cmd/replication"
import "cmd/stream"
import "cmd/transaction"
import "core:fmt"
import "core:net"
import "core:strings"
import "core:sys/linux"
import "dispatch"
import "resp"
import "store"

commands := map[string]dispatch.RunProc {
	"echo"     = cmd.echo,
	"ping"     = cmd.ping,
	"set"      = cmd.set,
	"get"      = cmd.get,
	"rpush"    = list.rpush,
	"lrange"   = list.lrange,
	"lpush"    = list.lpush,
	"llen"     = list.llen,
	"lpop"     = list.lpop,
	"blpop"    = list.blpop,
	"type"     = cmd.typ,
	"xadd"     = stream.xadd,
	"xrange"   = stream.xrange,
	"xread"    = stream.xread,
	"incr"     = transaction.incr,
	"multi"    = transaction.multi,
	"exec"     = transaction.exec,
	"discard"  = transaction.discard,
	"watch"    = locking.watch,
	"unwatch"  = locking.unwatch,
	"info"     = replication.info,
	"replconf" = replication.replconf,
	"psync"    = replication.psync,
}

handle_command :: proc(client: net.TCP_Socket, data: []u8, s: ^store.Storage, epfd: linux.Fd) {
	parsed, _ := resp.parse(data)
	client_fd := cast(i64)client
	client_tx, has_tx := s.transactions[client_fd]

	if has_tx && client_tx.state == .Active {
		command := strings.to_lower(parsed.items[0].str)
		if command == "exec" ||
		   command == "discard" ||
		   command == "watch" ||
		   command == "unwatch" {
			// Execute immediately
		} else {
			append(&client_tx.queued, resp.clone_value(&parsed))
			net.send_tcp(client, resp.Simple("QUEUED"))
			return
		}
	}

	if response, ok := match_cmd(s, &parsed, client, epfd).?; ok {
		net.send_tcp(client, transmute([]u8)response)
		return
	}

	if !store.is_blocked(s, client_fd) {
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

	if run, ok := commands[command]; ok {
		return run(s, parsed, client, epfd)
	}

	fmt.eprintf("Unknown command: %s\n", command)
	return nil
}
