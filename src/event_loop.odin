package odis

import "core:fmt"
import "core:net"
import "core:sys/linux"
import "store"

MAX_EVENTS :: 64

run :: proc(listener: net.TCP_Socket, store: ^store.Storage) {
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
	for {
		n, err := linux.epoll_wait(epfd, &events[0], MAX_EVENTS, -1)
		if err != .NONE {
			fmt.panicf("epoll_wait failed: %v", err)
		}

		for i in 0 ..< n {
			if events[i].data.fd == listener_fd {
				accept_clients(epfd, listener)
			} else {
				handle_client(epfd, events[i].data.fd, store)
			}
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

handle_client :: proc(epfd: linux.Fd, fd: linux.Fd, store: ^store.Storage) {
	client := cast(net.TCP_Socket)i64(fd)
	buf: [1024]u8
	bytes_read, recv_err := net.recv_tcp(client, buf[:])
	if recv_err != nil || bytes_read == 0 {
		linux.epoll_ctl(epfd, .DEL, fd, nil)
		net.close(client)
	} else {
		handle_command(client, buf[:bytes_read], store)
	}
}
