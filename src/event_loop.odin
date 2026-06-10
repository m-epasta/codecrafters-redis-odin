package odis

import "core:fmt"
import "core:net"
import "core:sys/linux"
import "core:time"
import "resp"
import "store"

MAX_EVENTS :: 64

run :: proc(listener: net.TCP_Socket, s: ^store.Storage) {
	listener_fd := linux.Fd(listener)

	epfd, err := linux.epoll_create1({})
	if err != .NONE {
		fmt.panicf("epoll_create1 failed: %v", err)
	}

	set_nonblocking(listener)

	event := linux.EPoll_Event {
		events = {.IN},
		data = {fd = listener_fd},
	}
	linux.epoll_ctl(epfd, .ADD, listener_fd, &event)

	events: [MAX_EVENTS]linux.EPoll_Event
	last_expiry := time.time_to_unix(time.now())
	for {
		n, err := linux.epoll_wait(epfd, &events[0], MAX_EVENTS, 100)
		if err != .NONE {
			fmt.panicf("epoll_wait failed: %v", err)
		}

		for i in 0 ..< n {
			if events[i].data.fd == listener_fd {
				accept_clients(epfd, listener)
			} else {
				handle_client(epfd, events[i].data.fd, s)
			}
		}

		now_ms := time.time_to_unix_nano(time.now()) / 1_000_000
		for i := len(s.blocked_clients) - 1; i >= 0; i -= 1 {
			bc := &s.blocked_clients[i]
			resolved := false

			for key in bc.keys {
				val := store.get(&s.trie, key)
				if val != nil {
					#partial switch &v in val.? {
					case [dynamic]string:
						if len(v) > 0 {
							elem := pop_front(&v)
							store.insert(s, key, v, 0)
							elements: [dynamic]string
							append(&elements, key)
							append(&elements, elem)
							response := resp.ConcreteArray(elements)
							net.send_tcp(cast(net.TCP_Socket)i64(bc.fd), response)
							client_fd := linux.Fd(bc.fd)
							client_event := linux.EPoll_Event{events = {.IN}, data = {fd = client_fd}}
							linux.epoll_ctl(linux.Fd(bc.epfd), .ADD, client_fd, &client_event)
							resolved = true
							break
						}
					}
				}
				if resolved { break }
			}

			if !resolved && bc.deadline > 0 && now_ms >= bc.deadline {
				net.send_tcp(cast(net.TCP_Socket)i64(bc.fd), resp.NullArray())
				client_fd := linux.Fd(bc.fd)
				client_event := linux.EPoll_Event{events = {.IN}, data = {fd = client_fd}}
				linux.epoll_ctl(linux.Fd(bc.epfd), .ADD, client_fd, &client_event)
				resolved = true
			}

			if resolved {
				store.unblock_client(s, i)
			}
		}

		now := time.time_to_unix(time.now())
		if now - last_expiry >= 2 {
			store.delete_expired(s)
			last_expiry = now
		}
	}
}

accept_clients :: proc(epfd: linux.Fd, listener: net.TCP_Socket) {
	for {
		client, _, accept_err := net.accept_tcp(listener)
		if accept_err != nil {
			break
		}
		set_nonblocking(client)
		client_fd := linux.Fd(client)
		client_event := linux.EPoll_Event {
			events = {.IN},
			data = {fd = client_fd},
		}
		linux.epoll_ctl(epfd, .ADD, client_fd, &client_event)
	}
}

handle_client :: proc(epfd: linux.Fd, fd: linux.Fd, s: ^store.Storage) {
	client := cast(net.TCP_Socket)i64(fd)
	buf: [1024]u8
	bytes_read, recv_err := net.recv_tcp(client, buf[:])
	if recv_err != nil || bytes_read == 0 {
		linux.epoll_ctl(epfd, .DEL, fd, nil)
		net.close(client)
	} else {
		handle_command(client, buf[:bytes_read], s, epfd)
	}
}
