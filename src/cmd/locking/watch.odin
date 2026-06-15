#+feature dynamic-literals
package locking

import "../../resp"
import "../../store"
import "core:net"
import "core:strings"
import "core:sys/linux"

watch :: proc(
	s: ^store.Storage,
	parsed: ^resp.Value,
	client: net.TCP_Socket,
	_: linux.Fd,
) -> Maybe([]u8) {
	if len(parsed.items) != 2 {
		return resp.Error("WRONG NUMBER OF ARGUMENTS")
	}

	key := strings.clone(parsed.items[1].str)

	if key == "" {
		return nil
	}

	// client_tx := s.transactions[cast(i64)client]
	//
	// if client_tx != nil && client_tx.state == .Active {
	// 	return resp.Error("WATCH inside a transaction is not allowed")
	// }
	//
	// val := store.get(&s.trie, key)
	// if val == nil {
	// 	return resp.Error("TRIED TO WATCH ON NON EXISTENT KEY")
	// }
	//
	// if client_tx == nil {
	// 	client_tx = new(store.Transaction)
	// 	client_tx.state = .Inactive
	// 	s.transactions[cast(i64)client] = client_tx
	// }
	//
	// append(&client_tx.lock, (struct {
	// 		key:   string,
	// 		value: ^store.StoreValue,
	// 	}){key, val.?})

	return resp.Ok()
}
