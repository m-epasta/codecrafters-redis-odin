package cmd

import "../resp"

// Returns argument as bulk string
echo :: proc(parsed: ^resp.Value) -> []u8 {
	return resp.Bulk(parsed.items[1].str)
}
